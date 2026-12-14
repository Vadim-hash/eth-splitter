// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/EthSplitter.sol";

contract EthSplitterTest is Test {
    EthSplitter splitter;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);

    function setUp() public {
        address[] memory payees = new address[](2);
        payees[0] = alice;
        payees[1] = bob;

        uint256[] memory shares = new uint256[](2);
        shares[0] = 70;
        shares[1] = 30;

        splitter = new EthSplitter(payees, shares);
    }

    function testDepositAndRelease() public {
        vm.deal(address(this), 1 ether);
        splitter.deposit{value: 1 ether}();

        assertEq(splitter.releasable(alice), 0.7 ether);
        assertEq(splitter.releasable(bob), 0.3 ether);

        splitter.release(payable(alice));
        assertEq(alice.balance, 0.7 ether);
        assertEq(splitter.releasable(alice), 0);
    }

    function testPauseBlocksRelease() public {
        vm.deal(address(this), 1 ether);
        splitter.deposit{value: 1 ether}();
        splitter.togglePause();

        vm.expectRevert(EthSplitter.Paused.selector);
        splitter.release(payable(alice));
    }
}
