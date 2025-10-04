// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {OddEvenBetting} from "../src/OddEvenBetting.sol";

/**
 * @title DeployOddEvenBetting
 * @notice Deployment script for OddEvenBetting contract
 * @dev Deploys to Sepolia testnet with Chainlink VRF V2.5
 */
contract DeployOddEvenBetting is Script {

    address constant SEPOLIA_VRF_COORDINATOR = 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B;
    bytes32 constant SEPOLIA_KEY_HASH = 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae; // 500 gwei
    
    // Initial funding for contract (so it can pay winners)
    uint256 constant INITIAL_FUNDING = 0.1 ether;
    
    function run() external returns (OddEvenBetting) {
        // Get subscription ID from environment
        uint256 subscriptionId = vm.envUint("VRF_SUBSCRIPTION_ID");
        
        // Get deployer private key
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        console.log("===========================================");
        console.log("Deploying OddEvenBetting to Sepolia...");
        console.log("===========================================");
        console.log("Deployer:", vm.addr(deployerPrivateKey));
        console.log("VRF Coordinator:", SEPOLIA_VRF_COORDINATOR);
        console.log("Subscription ID:", subscriptionId);
        console.log("Key Hash:", vm.toString(SEPOLIA_KEY_HASH));
        console.log("===========================================");
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy the contract
        OddEvenBetting bettingContract = new OddEvenBetting(
            subscriptionId,
            SEPOLIA_VRF_COORDINATOR,
            SEPOLIA_KEY_HASH
        );
        
        console.log("Contract deployed at:", address(bettingContract));
        
        // Fund the contract with initial ETH for payouts
        (bool success, ) = address(bettingContract).call{value: INITIAL_FUNDING}("");
        require(success, "Initial funding failed");
        
        console.log("Contract funded with:", INITIAL_FUNDING / 1e18, "ETH");
        console.log("Contract balance:", address(bettingContract).balance / 1e18, "ETH");
        
        vm.stopBroadcast();
        
        console.log("===========================================");
        console.log("DEPLOYMENT SUCCESSFUL!");
        console.log("===========================================");
        console.log("");
        console.log("IMPORTANT: Add this contract as a consumer to your VRF subscription!");
        console.log("Go to: https://vrf.chain.link");
        console.log("Add consumer address:", address(bettingContract));
        console.log("");
        console.log("Contract Details:");
        console.log("- Owner:", bettingContract.owner());
        console.log("- Min Bet:", bettingContract.minBet() / 1e18, "ETH");
        console.log("- Max Bet:", bettingContract.maxBet() / 1e18, "ETH");
        console.log("- Balance:", bettingContract.getBalance() / 1e18, "ETH");
        console.log("===========================================");
        
        return bettingContract;
    }
}