// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title VRFCoordinatorV2_5MockFixed
 * @notice A simplified mock VRF Coordinator for testing
 * @dev Simulates Chainlink VRF V2.5 behavior without external dependencies
 */
contract VRFCoordinatorV2_5MockFixed {
    uint256 private s_requestCounter = 1;
    
    struct Subscription {
        uint96 balance;
        address owner;
        address[] consumers;
    }
    
    mapping(uint256 => Subscription) private s_subscriptions;
    mapping(uint256 => address) private s_requestIdToConsumer;
    
    event SubscriptionCreated(uint256 indexed subId, address owner);
    event SubscriptionFunded(uint256 indexed subId, uint256 oldBalance, uint256 newBalance);
    event SubscriptionConsumerAdded(uint256 indexed subId, address consumer);
    event RandomWordsRequested(
        bytes32 indexed keyHash,
        uint256 requestId,
        uint256 preSeed,
        uint256 indexed subId,
        uint16 minimumRequestConfirmations,
        uint32 callbackGasLimit,
        uint32 numWords,
        bytes extraArgs,
        address indexed sender
    );
    event RandomWordsFulfilled(uint256 indexed requestId, uint256 outputSeed, uint96 payment, bool success);

    /**
     * @notice Create a new subscription
     * @return subId The subscription ID
     */
    function createSubscription() external returns (uint256 subId) {
        subId = s_requestCounter++;
        s_subscriptions[subId].owner = msg.sender;
        
        emit SubscriptionCreated(subId, msg.sender);
    }

    /**
     * @notice Fund a subscription with native tokens
     * @param subId The subscription ID to fund
     */
    function fundSubscription(uint256 subId, uint96 amount) external payable {
        Subscription storage sub = s_subscriptions[subId];
        uint96 oldBalance = sub.balance;
        sub.balance += amount;
        
        emit SubscriptionFunded(subId, oldBalance, sub.balance);
    }

    /**
     * @notice Add a consumer to a subscription
     * @param subId The subscription ID
     * @param consumer The consumer address to add
     */
    function addConsumer(uint256 subId, address consumer) external {
        Subscription storage sub = s_subscriptions[subId];
        sub.consumers.push(consumer);
        
        emit SubscriptionConsumerAdded(subId, consumer);
    }

    /**
     * @notice Request random words (called by consumer contract)
     * @param req The request parameters
     * @return requestId The request ID
     */
    function requestRandomWords(
        VRFV2PlusClient.RandomWordsRequest calldata req
    ) external returns (uint256 requestId) {
        requestId = s_requestCounter++;
        s_requestIdToConsumer[requestId] = msg.sender;
        
        emit RandomWordsRequested(
            req.keyHash,
            requestId,
            0, // preSeed
            req.subId,
            req.requestConfirmations,
            req.callbackGasLimit,
            req.numWords,
            req.extraArgs,
            msg.sender
        );
    }

    /**
     * @notice Fulfill random words (called by test to simulate VRF response)
     * @param requestId The request ID to fulfill
     * @param consumer The consumer contract address
     */
    function fulfillRandomWords(uint256 requestId, address consumer) external {
        // Generate a pseudo-random number based on block data
        // In tests, we'll override this with specific values
        uint256[] memory randomWords = new uint256[](1);
        randomWords[0] = uint256(keccak256(abi.encodePacked(block.timestamp, block.prevrandao, requestId)));
        
        // Call the consumer's fulfillRandomWords function
        VRFConsumerBaseV2Plus(consumer).rawFulfillRandomWords(requestId, randomWords);
        
        emit RandomWordsFulfilled(requestId, randomWords[0], 0, true);
    }

    /**
     * @notice Fulfill random words with specific random number (for testing)
     * @param requestId The request ID to fulfill
     * @param consumer The consumer contract address
     * @param randomWord The specific random number to use
     */
    function fulfillRandomWordsWithOverride(
        uint256 requestId,
        address consumer,
        uint256 randomWord
    ) external {
        uint256[] memory randomWords = new uint256[](1);
        randomWords[0] = randomWord;
        
        VRFConsumerBaseV2Plus(consumer).rawFulfillRandomWords(requestId, randomWords);
        
        emit RandomWordsFulfilled(requestId, randomWord, 0, true);
    }

    /**
     * @notice Get subscription details
     * @param subId The subscription ID
     */
    function getSubscription(uint256 subId) external view returns (
        uint96 balance,
        address owner,
        address[] memory consumers
    ) {
        Subscription memory sub = s_subscriptions[subId];
        return (sub.balance, sub.owner, sub.consumers);
    }
}