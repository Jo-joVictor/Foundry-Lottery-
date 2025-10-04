// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {OddEvenBetting} from "../src/OddEvenBetting.sol";
import {VRFCoordinatorV2_5MockFixed} from "./mocks/VRFCoordinatorV2_5MockFixed.sol";

/**
 * @title OddEvenBettingTest
 * @notice Comprehensive test suite for OddEvenBetting contract
 * @dev Uses VRFCoordinatorV2_5Mock to simulate Chainlink VRF locally
 */
contract OddEvenBettingTest is Test {
    /* Contracts */
    OddEvenBetting public bettingContract;
    VRFCoordinatorV2_5MockFixed public vrfCoordinator;

    /* Test Addresses */
    address public owner = makeAddr("owner");
    address public player1 = makeAddr("player1");
    address public player2 = makeAddr("player2");

    /* VRF Configuration */
    uint256 public constant SUBSCRIPTION_ID = 57839528992378455697534981327470442832524094587291419217362978594460458562797;
    bytes32 public constant KEY_HASH = 0x474e34a077df58807dbe9c96d3c009b23b3c6d0cce433e59bbf5b34f823bc56c;

    /* Test Constants */
    uint256 public constant STARTING_PLAYER_BALANCE = 10 ether;
    uint256 public constant INITIAL_CONTRACT_FUNDING = 20 ether;
    uint256 public constant MIN_BET = 0.01 ether;
    uint256 public constant MAX_BET = 1 ether;

    /* Events - copied from contract for testing */
    event BetPlaced(
        uint256 indexed requestId,
        address indexed player,
        uint256 amount,
        OddEvenBetting.BetChoice choice
    );

    event BetSettled(
        uint256 indexed requestId,
        address indexed player,
        uint256 randomNumber,
        bool won,
        uint256 payout
    );

    function setUp() public {
        // Start prank as owner for deployment
        vm.startPrank(owner);

        // Deploy VRF Coordinator Mock
        vrfCoordinator = new VRFCoordinatorV2_5MockFixed();

        // Create and fund subscription
        vrfCoordinator.createSubscription();
        vrfCoordinator.fundSubscription(SUBSCRIPTION_ID, 100 ether);

        // Deploy betting contract
        bettingContract = new OddEvenBetting(
            SUBSCRIPTION_ID,
            address(vrfCoordinator),
            KEY_HASH
        );

        // Add betting contract as consumer to subscription
        vrfCoordinator.addConsumer(SUBSCRIPTION_ID, address(bettingContract));

        // Fund the betting contract so it can pay winners
        vm.deal(address(bettingContract), INITIAL_CONTRACT_FUNDING);

        vm.stopPrank();

        // Fund test players
        vm.deal(player1, STARTING_PLAYER_BALANCE);
        vm.deal(player2, STARTING_PLAYER_BALANCE);
    }

    /*
                            DEPLOYMENT TESTS
    */

    function test_DeploymentSetsOwnerCorrectly() public view {
        assertEq(bettingContract.owner(), owner);
    }

    function test_DeploymentSetsMinBetCorrectly() public view {
        assertEq(bettingContract.minBet(), MIN_BET);
    }

    function test_DeploymentSetsMaxBetCorrectly() public view {
        assertEq(bettingContract.maxBet(), MAX_BET);
    }

    function test_ContractHasInitialBalance() public view {
        assertEq(bettingContract.getBalance(), INITIAL_CONTRACT_FUNDING);
    }

    /*
                            PLACE BET TESTS
    */

    function test_PlaceBetSucceedsWithValidAmount() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.1 ether;
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );

        // Check bet was stored
        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        assertEq(bet.player, player1);
        assertEq(bet.amount, betAmount);
        assertEq(uint8(bet.choice), uint8(OddEvenBetting.BetChoice.EVEN));
        assertFalse(bet.fulfilled);
        assertFalse(bet.won);

        vm.stopPrank();
    }

    function test_PlaceBetEmitsEvent() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.1 ether;
        
        // Expect event emission (we don't know requestId beforehand)
        vm.expectEmit(false, true, false, true);
        emit BetPlaced(0, player1, betAmount, OddEvenBetting.BetChoice.ODD);
        
        bettingContract.placeBet{value: betAmount}(OddEvenBetting.BetChoice.ODD);

        vm.stopPrank();
    }

    function test_PlaceBetRevertsIfAmountTooLow() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.001 ether; // Below minimum
        
        vm.expectRevert(OddEvenBetting.BetAmountTooLow.selector);
        bettingContract.placeBet{value: betAmount}(OddEvenBetting.BetChoice.EVEN);

        vm.stopPrank();
    }

    function test_PlaceBetRevertsIfAmountTooHigh() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 2 ether; // Above maximum
        
        vm.expectRevert(OddEvenBetting.BetAmountTooHigh.selector);
        bettingContract.placeBet{value: betAmount}(OddEvenBetting.BetChoice.EVEN);

        vm.stopPrank();
    }

    /*
                        VRF FULFILLMENT TESTS
    */

    function test_FulfillRandomWordsWithEvenNumberAndEvenChoice() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.1 ether;
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );
        
        vm.stopPrank();

        uint256 playerBalanceBefore = player1.balance;

        // Fulfill with even number (1234 is even) using our custom method
        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            1234
        );

        // Check bet was updated
        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        assertTrue(bet.fulfilled);
        assertTrue(bet.won);

        // Check player received 2x payout
        uint256 expectedPayout = betAmount * 2;
        assertEq(player1.balance, playerBalanceBefore + expectedPayout);
    }

    function test_FulfillRandomWordsWithOddNumberAndOddChoice() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.1 ether;
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.ODD
        );
        
        vm.stopPrank();

        uint256 playerBalanceBefore = player1.balance;

        // Fulfill with odd number (1235 is odd) using our custom method
        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            1235
        );

        // Check bet was updated
        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        assertTrue(bet.fulfilled);
        assertTrue(bet.won);

        // Check player received 2x payout
        uint256 expectedPayout = betAmount * 2;
        assertEq(player1.balance, playerBalanceBefore + expectedPayout);
    }

    function test_FulfillRandomWordsWithEvenNumberAndOddChoice() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.1 ether;
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.ODD
        );
        
        vm.stopPrank();

        uint256 playerBalanceBefore = player1.balance;

        // Fulfill with even number (100 is even)
        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            100
        );

        // Check bet was updated (lost)
        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        assertTrue(bet.fulfilled);
        assertFalse(bet.won);

        // Check player received no payout
        assertEq(player1.balance, playerBalanceBefore);
    }

    function test_FulfillRandomWordsWithOddNumberAndEvenChoice() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.1 ether;
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );
        
        vm.stopPrank();

        uint256 playerBalanceBefore = player1.balance;

        // Fulfill with odd number (999 is odd)
        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            999
        );

        // Check bet was updated (lost)
        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        assertTrue(bet.fulfilled);
        assertFalse(bet.won);

        // Check player received no payout
        assertEq(player1.balance, playerBalanceBefore);
    }

    function test_FulfillRandomWordsEmitsSettledEvent() public {
        vm.startPrank(player1);
        
        uint256 betAmount = 0.1 ether;
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );
        
        vm.stopPrank();

        // Expect BetSettled event
        vm.expectEmit(true, true, false, true);
        emit BetSettled(requestId, player1, 1234, true, betAmount * 2);

        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            1234
        );
    }

    /*
                        OWNER FUNCTIONS TESTS
    */

    function test_OwnerCanWithdrawFunds() public {
        uint256 withdrawAmount = 5 ether;
        uint256 ownerBalanceBefore = owner.balance;
        uint256 contractBalanceBefore = address(bettingContract).balance;

        vm.startPrank(owner);
        bettingContract.withdraw(withdrawAmount);
        vm.stopPrank();

        assertEq(owner.balance, ownerBalanceBefore + withdrawAmount);
        assertEq(address(bettingContract).balance, contractBalanceBefore - withdrawAmount);
    }

    function test_WithdrawRevertsIfNotOwner() public {
        vm.startPrank(player1);
        
        vm.expectRevert("Only callable by owner");
        bettingContract.withdraw(1 ether);
        
        vm.stopPrank();
    }

    function test_WithdrawRevertsIfInsufficientBalance() public {
        vm.startPrank(owner);
        
        uint256 excessiveAmount = address(bettingContract).balance + 1 ether;
        vm.expectRevert(OddEvenBetting.InsufficientContractBalance.selector);
        bettingContract.withdraw(excessiveAmount);
        
        vm.stopPrank();
    }

    function test_OwnerCanSetMinBet() public {
        uint256 newMinBet = 0.05 ether;

        vm.startPrank(owner);
        bettingContract.setMinBet(newMinBet);
        vm.stopPrank();

        assertEq(bettingContract.minBet(), newMinBet);
    }

    function test_SetMinBetRevertsIfNotOwner() public {
        vm.startPrank(player1);
        
        vm.expectRevert("Only callable by owner");
        bettingContract.setMinBet(0.05 ether);
        
        vm.stopPrank();
    }

    function test_OwnerCanSetMaxBet() public {
        uint256 newMaxBet = 5 ether;

        vm.startPrank(owner);
        bettingContract.setMaxBet(newMaxBet);
        vm.stopPrank();

        assertEq(bettingContract.maxBet(), newMaxBet);
    }

    function test_SetMaxBetRevertsIfNotOwner() public {
        vm.startPrank(player1);
        
        vm.expectRevert("Only callable by owner");
        bettingContract.setMaxBet(5 ether);
        
        vm.stopPrank();
    }

    function test_AnyoneCanFundContract() public {
        uint256 fundAmount = 1 ether;
        uint256 contractBalanceBefore = address(bettingContract).balance;

        vm.startPrank(player1);
        (bool success, ) = address(bettingContract).call{value: fundAmount}("");
        assertTrue(success);
        vm.stopPrank();

        assertEq(address(bettingContract).balance, contractBalanceBefore + fundAmount);
    }

    /*
                        INTEGRATION TESTS
    */

    function test_MultipleBetsCanBeProcessed() public {
        // Player 1 bets on EVEN
        vm.startPrank(player1);
        uint256 requestId1 = bettingContract.placeBet{value: 0.1 ether}(
            OddEvenBetting.BetChoice.EVEN
        );
        vm.stopPrank();

        // Player 2 bets on ODD
        vm.startPrank(player2);
        uint256 requestId2 = bettingContract.placeBet{value: 0.2 ether}(
            OddEvenBetting.BetChoice.ODD
        );
        vm.stopPrank();

        // Fulfill both
        vrfCoordinator.fulfillRandomWords(requestId1, address(bettingContract));
        vrfCoordinator.fulfillRandomWords(requestId2, address(bettingContract));

        // Both should be fulfilled
        assertTrue(bettingContract.getBet(requestId1).fulfilled);
        assertTrue(bettingContract.getBet(requestId2).fulfilled);
    }

    function test_ContractBalanceDecreasesAfterWinningBet() public {
        uint256 contractBalanceBefore = address(bettingContract).balance;
        uint256 betAmount = 0.5 ether;

        vm.startPrank(player1);
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );
        vm.stopPrank();

        // Fulfill with even number (player wins)
        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            1000
        );

        // Contract balance should decrease by betAmount (paid 2x, but received 1x)
        assertEq(
            address(bettingContract).balance,
            contractBalanceBefore - betAmount
        );
    }

    function test_ContractBalanceIncreasesAfterLosingBet() public {
        uint256 contractBalanceBefore = address(bettingContract).balance;
        uint256 betAmount = 0.5 ether;

        vm.startPrank(player1);
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );
        vm.stopPrank();

        // Fulfill with odd number (player loses)
        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            1001
        );

        // Contract balance should increase by betAmount (received bet, paid nothing)
        assertEq(
            address(bettingContract).balance,
            contractBalanceBefore + betAmount
        );
    }

    /*
                            FUZZ TESTS
    */

    function testFuzz_PlaceBetWithValidAmount(uint256 betAmount) public {
        // Bound the bet amount between min and max
        betAmount = bound(betAmount, MIN_BET, MAX_BET);

        vm.startPrank(player1);
        uint256 requestId = bettingContract.placeBet{value: betAmount}(
            OddEvenBetting.BetChoice.EVEN
        );

        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        assertEq(bet.amount, betAmount);
        vm.stopPrank();
    }

    function testFuzz_RandomNumberDeterminesWinner(uint256 randomNumber) public {
        vm.startPrank(player1);
        uint256 requestId = bettingContract.placeBet{value: 0.1 ether}(
            OddEvenBetting.BetChoice.EVEN
        );
        vm.stopPrank();

        vrfCoordinator.fulfillRandomWordsWithOverride(
            requestId, 
            address(bettingContract),
            randomNumber
        );

        OddEvenBetting.Bet memory bet = bettingContract.getBet(requestId);
        
        // If random number is even and choice was EVEN, should win
        bool isEven = (randomNumber % 2 == 0);
        if (isEven) {
            assertTrue(bet.won);
        } else {
            assertFalse(bet.won);
        }
    }
}