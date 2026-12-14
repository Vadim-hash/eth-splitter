// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract EthSplitter {
    error NotOwner();
    error Paused();
    error EmptyPayees();
    error LengthMismatch();
    error ZeroAddress();
    error ZeroShares();
    error DuplicatePayee();
    error ZeroDeposit();
    error NothingToRelease();
    error TransferFailed();

    address public owner;
    bool public isPaused;
    string public note;

    uint256 public totalShares;
    uint256 public totalReleased;

    mapping(address => uint256) public shares;
    mapping(address => uint256) public released;
    address[] private _payees;

    event PaymentReceived(address indexed from, uint256 amount);
    event PaymentReleased(address indexed to, uint256 amount);
    event NoteUpdated(string newNote);
    event PauseToggled(bool paused);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    constructor(address[] memory payees_, uint256[] memory shares_) payable {
        if (payees_.length == 0) revert EmptyPayees();
        if (payees_.length != shares_.length) revert LengthMismatch();

        owner = msg.sender;

        for (uint256 i = 0; i < payees_.length; ++i) {
            address account = payees_[i];
            uint256 share = shares_[i];

            if (account == address(0)) revert ZeroAddress();
            if (share == 0) revert ZeroShares();
            if (shares[account] > 0) revert DuplicatePayee();

            _payees.push(account);
            shares[account] = share;
            totalShares += share;
        }
    }

    receive() external payable {
        emit PaymentReceived(msg.sender, msg.value);
    }

    function deposit() external payable {
        if (msg.value == 0) revert ZeroDeposit();
        emit PaymentReceived(msg.sender, msg.value);
    }

    function setNote(string calldata newNote) external onlyOwner {
        note = newNote;
        emit NoteUpdated(newNote);
    }

    function togglePause() external onlyOwner {
        isPaused = !isPaused;
        emit PauseToggled(isPaused);
    }

    function releasable(address account) public view returns (uint256) {
        uint256 totalReceived = address(this).balance + totalReleased;
        uint256 entitled = (totalReceived * shares[account]) / totalShares;
        return entitled - released[account];
    }

    function release(address payable account) external {
        if (isPaused) revert Paused();
        uint256 payment = releasable(account);
        if (payment == 0) revert NothingToRelease();

        released[account] += payment;
        totalReleased += payment;

        (bool ok, ) = account.call{value: payment}("");
        if (!ok) revert TransferFailed();

        emit PaymentReleased(account, payment);
    }

    function getPayees() external view returns (address[] memory) {
        return _payees;
    }
}
