// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {OddEvenBetting} from "../src/OddEvenBetting.sol";

/**
 * @title InteractOddEvenBetting
 * @notice Interaction scripts for OddEvenBetting contract
 * @dev Provides various functions to interact with deployed contract
 */
contract InteractOddEvenBetting is Script {
    
    // Get contract address from environment or use a default
    function getContract() internal view returns (OddEvenBetting) {
        address contractAddress = vm.envAddress("CONTRACT_ADDRESS");
        return OddEvenBetting(payable(contractAddress));
    }

    /**
     * @notice Place a bet on EVEN (0)
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "placeBetEven(uint256)" <amount_in_wei> --rpc-url sepolia --broadcast
     */
    function placeBetEven(uint256 betAmount) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Placing bet on EVEN");
        console.log("===========================================");
        console.log("Player:", vm.addr(deployerPrivateKey));
        console.log("Contract:", address(bettingContract));
        console.log("Bet Amount (wei):", betAmount);
        console.log("===========================================");
        
        vm.startBroadcast(deployerPrivateKey);
        
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );
        
        vm.stopBroadcast();
        
        console.log("Bet placed successfully!");
        console.log("Request ID:", requestId);
        console.log("===========================================");
        console.log("Waiting for Chainlink VRF to fulfill...");
        console.log("Check your bet status with: getBetStatus(", requestId, ")");
        console.log("===========================================");
    }

    /**
     * @notice Place a bet on ODD (1)
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "placeBetOdd(uint256)" <amount_in_wei> --rpc-url sepolia --broadcast
     */
    function placeBetOdd(uint256 betAmount) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Placing bet on ODD");
        console.log("===========================================");
        console.log("Player:", vm.addr(deployerPrivateKey));
        console.log("Contract:", address(bettingContract));
        console.log("Bet Amount (wei):", betAmount);
        console.log("===========================================");
        
        vm.startBroadcast(deployerPrivateKey);
        
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.ODD
        );
        
        vm.stopBroadcast();
        
        console.log("Bet placed successfully!");
        console.log("Request ID:", requestId);
        console.log("===========================================");
        console.log("Waiting for Chainlink VRF to fulfill...");
        console.log("Check your bet status with: getBetStatus(", requestId, ")");
        console.log("===========================================");
    }

    /**
     * @notice Get bet status by request ID
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "getBetStatus(uint256)" <request_id> --rpc-url sepolia
     */
    function getBetStatus(uint256 requestId) external view {
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Checking Bet Status");
        console.log("===========================================");
        console.log("Request ID:", requestId);
        console.log("Contract:", address(bettingContract));
        console.log("===========================================");
        
        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        
        console.log("Player:", bet.player);
        console.log("Amount (wei):", bet.amount);
        console.log("Choice:", bet.choice == OddEvenBetting.BetChoice.EVEN ? "EVEN" : "ODD");
        console.log("Fulfilled:", bet.fulfilled);
        
        if (bet.fulfilled) {
            console.log("Result:", bet.won ? "WON!" : "LOST");
            if (bet.won) {
                console.log("Payout (wei):", bet.amount * 2);
            }
        } else {
            console.log("Status: Waiting for VRF fulfillment...");
        }
        console.log("===========================================");
    }

    /**
     * @notice Fund the contract with ETH for payouts
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "fundContract(uint256)" <amount_in_wei> --rpc-url sepolia --broadcast
     */
    function fundContract(uint256 amount) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Funding Contract");
        console.log("===========================================");
        console.log("Contract:", address(bettingContract));
        console.log("Amount (wei):", amount);
        console.log("===========================================");
        
        vm.startBroadcast(deployerPrivateKey);
        
        (bool success, ) = address(bettingContract).call{value: amount}("");
        require(success, "Funding failed");
        
        vm.stopBroadcast();
        
        console.log("Contract funded successfully!");
        console.log("New balance (wei):", bettingContract.getBalance());
        console.log("===========================================");
    }

    /**
     * @notice Withdraw funds from contract (owner only)
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "withdrawFunds(uint256)" <amount_in_wei> --rpc-url sepolia --broadcast
     */
    function withdrawFunds(uint256 amount) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Withdrawing Funds");
        console.log("===========================================");
        console.log("Contract:", address(bettingContract));
        console.log("Amount (wei):", amount);
        console.log("Current Balance (wei):", bettingContract.getBalance());
        console.log("===========================================");
        
        vm.startBroadcast(deployerPrivateKey);
        
        bettingContract.withdraw(amount);
        
        vm.stopBroadcast();
        
        console.log("Withdrawal successful!");
        console.log("New balance (wei):", bettingContract.getBalance());
        console.log("===========================================");
    }

    /**
     * @notice Update minimum bet (owner only)
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "updateMinBet(uint256)" <amount_in_wei> --rpc-url sepolia --broadcast
     */
    function updateMinBet(uint256 newMinBet) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Updating Minimum Bet");
        console.log("===========================================");
        console.log("Contract:", address(bettingContract));
        console.log("Old Min Bet (wei):", bettingContract.minBet());
        console.log("New Min Bet (wei):", newMinBet);
        console.log("===========================================");
        
        vm.startBroadcast(deployerPrivateKey);
        
        bettingContract.setMinBet(newMinBet);
        
        vm.stopBroadcast();
        
        console.log("Minimum bet updated successfully!");
        console.log("Current Min Bet (wei):", bettingContract.minBet());
        console.log("===========================================");
    }

    /**
     * @notice Update maximum bet (owner only)
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "updateMaxBet(uint256)" <amount_in_wei> --rpc-url sepolia --broadcast
     */
    function updateMaxBet(uint256 newMaxBet) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Updating Maximum Bet");
        console.log("===========================================");
        console.log("Contract:", address(bettingContract));
        console.log("Old Max Bet (wei):", bettingContract.maxBet());
        console.log("New Max Bet (wei):", newMaxBet);
        console.log("===========================================");
        
        vm.startBroadcast(deployerPrivateKey);
        
        bettingContract.setMaxBet(newMaxBet);
        
        vm.stopBroadcast();
        
        console.log("Maximum bet updated successfully!");
        console.log("Current Max Bet (wei):", bettingContract.maxBet());
        console.log("===========================================");
    }

    /**
     * @notice Get contract information
     * @dev Usage: forge script script/Interactions.s.sol:InteractOddEvenBetting --sig "getContractInfo()" --rpc-url sepolia
     */
    function getContractInfo() external view {
        OddEvenBetting bettingContract = getContract();
        
        console.log("===========================================");
        console.log("Contract Information");
        console.log("===========================================");
        console.log("Contract Address:", address(bettingContract));
        console.log("Owner:", bettingContract.owner());
        console.log("Balance (wei):", bettingContract.getBalance());
        console.log("Min Bet (wei):", bettingContract.minBet());
        console.log("Max Bet (wei):", bettingContract.maxBet());
        console.log("===========================================");
    }
}

/**
 * @title QuickBet
 * @notice Quick betting scripts with common amounts
 */
contract QuickBet is Script {
    
    function getContract() internal view returns (OddEvenBetting) {
        address contractAddress = vm.envAddress("CONTRACT_ADDRESS");
        return OddEvenBetting(payable(contractAddress));
    }

    /**
     * @notice Quick bet: 0.01 ETH on EVEN
     * @dev Usage: forge script script/Interactions.s.sol:QuickBet --sig "bet001Even()" --rpc-url sepolia --broadcast
     */
    function bet001Even() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("Quick Bet: 0.01 ETH on EVEN");
        
        vm.startBroadcast(deployerPrivateKey);
        uint256 requestId = bettingContract.placeBet{value: 0.01 ether}(
            OddEvenBetting.BetChoice.EVEN
        );
        vm.stopBroadcast();
        
        console.log("Request ID:", requestId);
    }

    /**
     * @notice Quick bet: 0.01 ETH on ODD
     * @dev Usage: forge script script/Interactions.s.sol:QuickBet --sig "bet001Odd()" --rpc-url sepolia --broadcast
     */
    function bet001Odd() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("Quick Bet: 0.01 ETH on ODD");
        
        vm.startBroadcast(deployerPrivateKey);
        uint256 requestId = bettingContract.placeBet{value: 0.01 ether}(
            OddEvenBetting.BetChoice.ODD
        );
        vm.stopBroadcast();
        
        console.log("Request ID:", requestId);
    }

    /**
     * @notice Quick bet: 0.1 ETH on EVEN
     * @dev Usage: forge script script/Interactions.s.sol:QuickBet --sig "bet01Even()" --rpc-url sepolia --broadcast
     */
    function bet01Even() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("Quick Bet: 0.1 ETH on EVEN");
        
        vm.startBroadcast(deployerPrivateKey);
        uint256 requestId = bettingContract.placeBet{value: 0.1 ether}(
            OddEvenBetting.BetChoice.EVEN
        );
        vm.stopBroadcast();
        
        console.log("Request ID:", requestId);
    }

    /**
     * @notice Quick bet: 0.1 ETH on ODD
     * @dev Usage: forge script script/Interactions.s.sol:QuickBet --sig "bet01Odd()" --rpc-url sepolia --broadcast
     */
    function bet01Odd() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        OddEvenBetting bettingContract = getContract();
        
        console.log("Quick Bet: 0.1 ETH on ODD");
        
        vm.startBroadcast(deployerPrivateKey);
        uint256 requestId = bettingContract.placeBet{value: 0.1 ether}(
            OddEvenBetting.BetChoice.ODD
        );
        vm.stopBroadcast();
        
        console.log("Request ID:", requestId);
    }
}