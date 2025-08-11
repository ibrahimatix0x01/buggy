// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Test.sol";
import "../src/BuggyContract.sol";

contract BuggyContractTest is Test {
    BuggyContract buggyContract;

    // ============ Setup ============
    function setUp() public {
        // Deploy contract with 1 ETH
        buggyContract = new BuggyContract{value: 1 ether}();
    }

    // ============ Unit Tests ============

    /// Test: Should allow transfer when contract has enough ETH balance
    function test_Unit_TransferWithSufficientContractBalance() public {
        address recipient = makeAddr("recipient");

        // Transfer 0.5 ether from owner's internal balance
        buggyContract.transfer(recipient, 0.5 ether);

        assertEq(
            buggyContract.balances(recipient),
            0.5 ether,
            "Recipient should have 0.5 ETH"
        );
        assertEq(
            buggyContract.balances(address(this)),
            0.5 ether,
            "Owner should have 0.5 ETH left"
        );
    }

    /// Test: Should fail due to unnecessary balance check (demonstrates the bug)
    function test_Unit_TransferWithInsufficientContractBalance() public {
        address recipient = makeAddr("recipient");

        // Set contract's actual ETH balance to 0
        vm.deal(address(buggyContract), 0);

        // Expect revert due to unnecessary require()
        vm.expectRevert("Contract does not have enough balance");
        buggyContract.transfer(recipient, 0.5 ether);
    }

    // ============ Integration Tests ============

    /// Integration Test: Simulate external contract interaction
    function test_Integration_TransferAfterExternalDrain() public {
        address user = makeAddr("user");
        address recipient = makeAddr("recipient");

        //  Compute storage slot for balances[user]
        bytes32 userBalanceSlot = keccak256(abi.encode(user, uint256(0)));

        //  Write 1 ether directly to balances[user] via storage
        vm.store(
            address(buggyContract),
            userBalanceSlot,
            bytes32(uint256(1 ether))
        );

        // Ensure the contract has 1 ETH
        vm.deal(address(buggyContract), 1 ether);

        //  Drain ETH FROM the contract TO user
        buggyContract.withdraw(user, address(buggyContract).balance);

        // Verify: contract ETH balance is now 0
        assertEq(
            address(buggyContract).balance,
            0,
            "Contract ETH balance should be 0"
        );
        assertEq(
            buggyContract.balances(user),
            1 ether,
            "User internal balance should still be 1 ETH"
        );

        // Attempt to transfer — fails due to bug!
        vm.prank(user);
        vm.expectRevert("Contract does not have enough balance");
        buggyContract.transfer(recipient, 0.5 ether);
    }
}
