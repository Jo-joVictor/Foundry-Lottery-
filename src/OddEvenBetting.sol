// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title OddEvenBetting
 * @notice A betting game where players bet on odd or even numbers
 * @dev Uses Chainlink VRF V2.5 for verifiable randomness
 */
contract OddEvenBetting is VRFConsumerBaseV2Plus {
    
    /* Type declarations */
    enum BetChoice {
        EVEN, // 0
        ODD   // 1
    }

    struct Bet {
        address player;      // Who placed the bet
        uint256 amount;      // How much they bet
        BetChoice choice;    // Their choice (odd or even)
        bool fulfilled;      // Has the random number been received?
        bool won;           // Did they win?
    }

    /* State Variables */
    
    // Chainlink VRF Configuration
    uint256 private s_subscriptionId;        // Our VRF subscription ID
    bytes32 private s_keyHash;               // Gas lane key hash
    uint32 private constant CALLBACK_GAS_LIMIT = 200000; // Gas for callback
    uint16 private constant REQUEST_CONFIRMATIONS = 3;   // Block confirmations
    uint32 private constant NUM_WORDS = 1;               // How many random numbers we need

    // Game State
    mapping(uint256 => Bet) public bets;     // requestId => Bet details
    uint256 public minBet = 0.01 ether;      // Minimum bet amount
    uint256 public maxBet = 1 ether;         // Maximum bet amount

    /* Events */
    event BetPlaced(
        uint256 indexed requestId,
        address indexed player,
        uint256 amount,
        BetChoice choice
    );

    event BetSettled(
        uint256 indexed requestId,
        address indexed player,
        uint256 randomNumber,
        bool won,
        uint256 payout
    );

    /* Errors */
    error BetAmountTooLow();
    error BetAmountTooHigh();
    error InsufficientContractBalance();
    error BetNotFound();
    error BetAlreadySettled();
    error WithdrawFailed();

    /**
     * @notice Constructor - Sets up Chainlink VRF
     * @param subscriptionId The Chainlink VRF subscription ID
     * @param vrfCoordinator The address of the VRF Coordinator contract
     * @param keyHash The gas lane key hash (determines gas price)
     */
    constructor(
        uint256 subscriptionId,
        address vrfCoordinator,
        bytes32 keyHash
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        s_subscriptionId = subscriptionId;
        s_keyHash = keyHash;
    }

    /**
     * @notice Place a bet on odd or even
     * @param choice The player's choice (0 = EVEN, 1 = ODD)
     * @return requestId The Chainlink VRF request ID
     */
    function placeBet(BetChoice choice) external payable returns (uint256 requestId) {
        // Validation
        if (msg.value < minBet) revert BetAmountTooLow();
        if (msg.value > maxBet) revert BetAmountTooHigh();
        
        // Check contract has enough balance to pay potential winner (2x bet)
        if (address(this).balance < msg.value * 2) {
            revert InsufficientContractBalance();
        }

        // Request random number from Chainlink VRF
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: CALLBACK_GAS_LIMIT,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );

        // Store bet details
        bets[requestId] = Bet({
            player: msg.sender,
            amount: msg.value,
            choice: choice,
            fulfilled: false,
            won: false
        });

        emit BetPlaced(requestId, msg.sender, msg.value, choice);
    }

    /**
     * @notice Callback function called by Chainlink VRF with random number
     * @dev This is called by the VRF Coordinator - only it can call this
     * @param requestId The request ID
     * @param randomWords Array of random numbers (we only use the first one)
     */
    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) internal override {
        Bet storage bet = bets[requestId];
        
        // Get the random number
        uint256 randomNumber = randomWords[0];
        
        // Determine if the number is odd or even
        bool isEven = (randomNumber % 2 == 0);
        
        // Check if player won
        bool playerWon = (isEven && bet.choice == BetChoice.EVEN) || 
                        (!isEven && bet.choice == BetChoice.ODD);
        
        // Update bet state
        bet.fulfilled = true;
        bet.won = playerWon;

        uint256 payout = 0;
        
        // Pay winner
        if (playerWon) {
            payout = bet.amount * 2;
            (bool success, ) = bet.player.call{value: payout}("");
            require(success, "Transfer failed");
        }

        emit BetSettled(requestId, bet.player, randomNumber, playerWon, payout);
    }

    /**
     * @notice Owner can fund the contract to ensure payouts
     */
    receive() external payable {}

    /**
     * @notice Owner can withdraw funds from the contract
     * @param amount The amount to withdraw
     */
    function withdraw(uint256 amount) external onlyOwner {
        if (amount > address(this).balance) revert InsufficientContractBalance();
        
        (bool success, ) = owner().call{value: amount}("");
        if (!success) revert WithdrawFailed();
    }

    /**
     * @notice Owner can update minimum bet
     * @param newMinBet The new minimum bet amount
     */
    function setMinBet(uint256 newMinBet) external onlyOwner {
        minBet = newMinBet;
    }

    /**
     * @notice Owner can update maximum bet
     * @param newMaxBet The new maximum bet amount
     */
    function setMaxBet(uint256 newMaxBet) external onlyOwner {
        maxBet = newMaxBet;
    }

    /**
     * @notice Get bet details
     * @param requestId The request ID
     */
    function getBet(uint256 requestId) external view returns (Bet memory) {
        return bets[requestId];
    }

    /**
     * @notice Get contract balance
     */
    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}