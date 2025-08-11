// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract BuggyContract {
    mapping(address => uint256) public balances;

    constructor() payable {
        // Initialize the contract with some funds
        balances[msg.sender] = msg.value;
    }

    function transfer(address recipient, uint256 amount) public {
        //  BUG: Unnecessary balance check — we're not sending ETH, just updating internal balances
        require(
            address(this).balance >= amount,
            "Contract does not have enough balance"
        );

        // Transfer the internal balance
        balances[recipient] += amount;
        balances[msg.sender] -= amount;
    }

    // Added: Allows the contract to send its ETH (for testing only)
    function withdraw(address to, uint256 value) public {
        (bool success, ) = payable(to).call{value: value}("");
        require(success, "Failed to send ETH");
    }
}
