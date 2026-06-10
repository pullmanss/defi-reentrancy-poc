// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/EtherVault.sol";
import "../src/SecureEtherVault.sol";
import "./ReentrancyAttacker.sol";

contract ReentrancyTest is Test {
    EtherVault public vulnVault;
    SecureEtherVault public secureVault;
    ReentrancyAttacker public attacker;

    address public alice = address(0x1);
    address public bob = address(0x2);
    address public hacker = address(0x9);

    function setUp() public {
        vulnVault = new EtherVault();
        secureVault = new SecureEtherVault();

        vm.deal(alice, 5 ether);
        vm.deal(bob, 5 ether);
        vm.deal(hacker, 1 ether);
    }

    function testExploitReentrancy() public {
        vm.prank(alice);
        vulnVault.deposit{value: 5 ether}();
        vm.prank(bob);
        vulnVault.deposit{value: 5 ether}();

        assertEq(vulnVault.getBalance(), 10 ether);

        vm.startPrank(hacker);
        attacker = new ReentrancyAttacker(address(vulnVault));

        attacker.attack{value: 1 ether}();
        vm.stopPrank();

        assertEq(vulnVault.getBalance(), 0 ether);
        assertEq(address(attacker).balance, 11 ether);
    }

    function testExploitFailsOnSecureVault() public {
        vm.prank(alice);
        secureVault.deposit{value: 5 ether}();
        vm.prank(bob);
        secureVault.deposit{value: 5 ether}();

        vm.startPrank(hacker);
        attacker = new ReentrancyAttacker(address(secureVault));

        vm.expectRevert();
        attacker.attack{value: 1 ether}();
        vm.stopPrank();

        assertEq(secureVault.getBalance(), 10 ether);
    }
}
