# OddEvenBetting Contract

A decentralized betting game where players bet on whether a randomly generated number will be odd or even. Built with Solidity and uses Chainlink VRF V2.5 for verifiable randomness.

## Overview

OddEvenBetting is a smart contract that allows users to place bets on whether a Chainlink VRF-generated random number will be odd or even. Winners receive double their bet amount (2x payout).

### How It Works

1. Player places a bet and chooses either ODD or EVEN
2. Contract requests a random number from Chainlink VRF
3. Chainlink VRF returns a verifiable random number
4. Contract determines if the number is odd or even
5. If player's choice matches, they receive 2x their bet amount
6. If player loses, their bet stays in the contract

## Contract Architecture

### Inheritance

```solidity
contract OddEvenBetting is VRFConsumerBaseV2Plus
```

The contract inherits from `VRFConsumerBaseV2Plus`, which provides:
- Integration with Chainlink VRF V2.5
- Ownership functionality via `onlyOwner` modifier
- Callback mechanism for receiving random numbers

### Key Components

#### State Variables

```solidity
uint256 private s_subscriptionId;        // Chainlink VRF subscription ID
bytes32 private s_keyHash;               // Gas lane key hash
uint32 private constant CALLBACK_GAS_LIMIT = 200000;
uint16 private constant REQUEST_CONFIRMATIONS = 3;
uint32 private constant NUM_WORDS = 1;
mapping(uint256 => Bet) public bets;     // requestId => Bet details
uint256 public minBet = 0.01 ether;
uint256 public maxBet = 1 ether;
```

#### Bet Structure

```solidity
struct Bet {
    address player;      // Who placed the bet
    uint256 amount;      // How much they bet
    BetChoice choice;    // Their choice (odd or even)
    bool fulfilled;      // Has the random number been received?
    bool won;           // Did they win?
}
```

#### Enums

```solidity
enum BetChoice {
    EVEN,  // 0
    ODD    // 1
}
```

## Features

- **Verifiable Randomness**: Uses Chainlink VRF for provably fair outcomes
- **Configurable Betting Limits**: Owner can set minimum and maximum bet amounts
- **Automatic Payouts**: Winners automatically receive 2x their bet
- **Owner Controls**: Contract owner can fund, withdraw, and configure parameters
- **Event Logging**: All bets and settlements are logged on-chain

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Sepolia testnet ETH
- Chainlink VRF V2.5 subscription

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd bet-foundry
```

2. Install dependencies:
```bash
forge install
```

3. Create a `.env` file:
```bash
PRIVATE_KEY=your_private_key_here
VRF_SUBSCRIPTION_ID=your_subscription_id
SEPOLIA_RPC_URL=your_rpc_url
CONTRACT_ADDRESS=deployed_contract_address
ETHERSCAN_API_KEY=your_etherscan_api_key
```

## Deployment

### Step 1: Get a Chainlink VRF Subscription

1. Go to [vrf.chain.link](https://vrf.chain.link)
2. Connect your wallet
3. Create a new subscription
4. Fund it with LINK tokens
5. Copy your subscription ID

### Step 2: Deploy the Contract

```bash
forge script script/Deploy.s.sol:DeployOddEvenBetting \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --verify
```

### Step 3: Add Contract as VRF Consumer

This is critical - without this step, all bets will fail!

1. Go to [vrf.chain.link](https://vrf.chain.link)
2. Select your subscription
3. Click "Add Consumer"
4. Paste your deployed contract address
5. Confirm the transaction

### Deployment Output

```
Contract deployed at: 0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788
Owner: 0x3A5525d06AeE6da10B384218C7F02006F53a1501
Min Bet: 10000000000000000 wei (0.01 ETH)
Max Bet: 1000000000000000000 wei (1 ETH)
Balance: 100000000000000000 wei (0.1 ETH)
```

## Contract Interactions

### View Functions

#### Get Contract Information

```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "getContractInfo()" \
  --rpc-url $SEPOLIA_RPC_URL
```

**Output:**
```
Contract Address: 0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788
Owner: 0x3A5525d06AeE6da10B384218C7F02006F53a1501
Balance (wei): 100000000000000000
Min Bet (wei): 10000000000000000
Max Bet (wei): 1000000000000000000
```

#### Check Bet Status

```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "getBetStatus(uint256)" <REQUEST_ID> \
  --rpc-url $SEPOLIA_RPC_URL
```

**Output:**
```
Request ID: 123456789
Player: 0x3A5525d06AeE6da10B384218C7F02006F53a1501
Amount (wei): 10000000000000000
Choice: EVEN
Fulfilled: true
Result: WON!
Payout (wei): 20000000000000000
```

### Placing Bets

#### Quick Bet Functions

**Bet 0.01 ETH on EVEN:**
```bash
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet001Even()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Bet 0.01 ETH on ODD:**
```bash
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet001Odd()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Bet 0.1 ETH on EVEN:**
```bash
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet01Even()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Bet 0.1 ETH on ODD:**
```bash
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet01Odd()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

#### Custom Amount Bets

**Place bet on EVEN with custom amount:**
```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "placeBetEven(uint256)" <AMOUNT_IN_WEI> \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Place bet on ODD with custom amount:**
```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "placeBetOdd(uint256)" <AMOUNT_IN_WEI> \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Examples:**
```bash
# Bet 0.05 ETH on EVEN
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "placeBetEven(uint256)" 50000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast

# Bet 0.5 ETH on ODD
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "placeBetOdd(uint256)" 500000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

### Owner-Only Functions

#### Fund the Contract

The contract needs ETH to pay winners. Owner can add funds:

```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "fundContract(uint256)" <AMOUNT_IN_WEI> \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Example - Fund with 0.5 ETH:**
```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "fundContract(uint256)" 500000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

#### Withdraw Funds

Owner can withdraw funds from the contract:

```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "withdrawFunds(uint256)" <AMOUNT_IN_WEI> \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Example - Withdraw 0.2 ETH:**
```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "withdrawFunds(uint256)" 200000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

#### Update Minimum Bet

```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "updateMinBet(uint256)" <NEW_MIN_BET_IN_WEI> \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Example - Set minimum bet to 0.005 ETH:**
```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "updateMinBet(uint256)" 5000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

#### Update Maximum Bet

```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "updateMaxBet(uint256)" <NEW_MAX_BET_IN_WEI> \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**Example - Set maximum bet to 2 ETH:**
```bash
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "updateMaxBet(uint256)" 2000000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

## Betting with Different Addresses

To allow different users to place bets, they need to interact with the contract using their own private keys.

### Method 1: Using Different .env Files

Create separate environment files for each user:

**.env.user1:**
```bash
PRIVATE_KEY=user1_private_key
CONTRACT_ADDRESS=0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788
SEPOLIA_RPC_URL=your_rpc_url
```

**.env.user2:**
```bash
PRIVATE_KEY=user2_private_key
CONTRACT_ADDRESS=0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788
SEPOLIA_RPC_URL=your_rpc_url
```

**User 1 places bet:**
```bash
source .env.user1
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet001Even()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

**User 2 places bet:**
```bash
source .env.user2
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet001Odd()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

### Method 2: Using Command Line Arguments

Override the private key directly in the command:

**User 1 places bet:**
```bash
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet001Even()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key 0xUSER1_PRIVATE_KEY \
  --broadcast
```

**User 2 places bet:**
```bash
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet001Odd()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key 0xUSER2_PRIVATE_KEY \
  --broadcast
```

### Method 3: Direct Contract Interaction (Cast)

Users can interact directly with the contract using Cast:

**Place bet on EVEN:**
```bash
cast send 0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788 \
  "placeBet(uint8)" 0 \
  --value 0.01ether \
  --private-key 0xUSER_PRIVATE_KEY \
  --rpc-url $SEPOLIA_RPC_URL
```

**Place bet on ODD:**
```bash
cast send 0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788 \
  "placeBet(uint8)" 1 \
  --value 0.05ether \
  --private-key 0xUSER_PRIVATE_KEY \
  --rpc-url $SEPOLIA_RPC_URL
```

**Check bet status:**
```bash
cast call 0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788 \
  "getBet(uint256)" <REQUEST_ID> \
  --rpc-url $SEPOLIA_RPC_URL
```

## Testing

### Run All Tests

```bash
forge test
```

### Run Specific Test

```bash
forge test --match-test testPlaceBet -vvv
```

### Run Tests with Gas Report

```bash
forge test --gas-report
```

### Fork Testing

Test against live Sepolia network:

```bash
forge test --fork-url $SEPOLIA_RPC_URL -vvv
```

## Wei to ETH Conversion Reference

```
Wei Value               ETH Value
10000000000000000      = 0.01 ETH
50000000000000000      = 0.05 ETH
100000000000000000     = 0.1 ETH
500000000000000000     = 0.5 ETH
1000000000000000000    = 1 ETH
```

**Formula:** `ETH = Wei / 1000000000000000000` or `ETH = Wei / 1e18`

## Complete Betting Workflow Example

```bash
# 1. Set environment variables
export CONTRACT_ADDRESS=0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788
export SEPOLIA_RPC_URL=your_rpc_url

# 2. Check contract balance
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "getContractInfo()" \
  --rpc-url $SEPOLIA_RPC_URL

# 3. Fund contract if needed (owner only)
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "fundContract(uint256)" 500000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast

# 4. Place a bet
forge script script/Interactions.s.sol:QuickBet \
  --sig "bet001Even()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast

# Output: Request ID: 123456789

# 5. Wait 30-60 seconds for VRF fulfillment

# 6. Check bet result
forge script script/Interactions.s.sol:InteractOddEvenBetting \
  --sig "getBetStatus(uint256)" 123456789 \
  --rpc-url $SEPOLIA_RPC_URL
```

## Security Considerations

### Contract Security

1. **Reentrancy Protection**: Uses checks-effects-interactions pattern
2. **Access Control**: Owner-only functions protected by `onlyOwner` modifier
3. **Input Validation**: Validates bet amounts and contract balance before accepting bets
4. **Verifiable Randomness**: Uses Chainlink VRF for tamper-proof randomness

### User Security

1. **Never share private keys**
2. **Use hardware wallets for production**
3. **Verify contract address before interacting**
4. **Start with small test bets on testnet**
5. **Check contract balance before betting to ensure it can pay winners**

### Important Limitations

1. **Contract Balance**: Contract must have at least 2x the bet amount to accept bets
2. **VRF Delays**: Results take 3-5 blocks (30-60 seconds) to be fulfilled
3. **Gas Costs**: VRF requests consume more gas than regular transactions
4. **LINK Tokens**: Subscription must have sufficient LINK for VRF requests

## Troubleshooting

### Bet Transaction Fails

**Problem:** Transaction reverts when placing bet

**Solutions:**
- Check if contract has sufficient balance (needs 2x bet amount)
- Verify contract is added as VRF consumer
- Ensure bet amount is between minBet and maxBet
- Check you have enough ETH for gas + bet amount

### VRF Request Not Fulfilled

**Problem:** Bet status shows `fulfilled: false` for a long time

**Solutions:**
- Wait at least 3-5 blocks (30-60 seconds)
- Check VRF subscription has sufficient LINK
- Verify contract is added as consumer
- Check Chainlink VRF status at [status.chain.link](https://status.chain.link)

### Owner Functions Fail

**Problem:** Cannot call owner-only functions

**Solutions:**
- Verify you're using the owner's private key
- Check contract owner with `getContractInfo()`
- Ensure you're not using a different account

## Contract Addresses

### Sepolia Testnet

- **VRF Coordinator:** `0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B`
- **Key Hash (500 gwei):** `0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae`
- **Deployed Contract:** `0x9e1dAdfb93EFb79a55B9E11E9b7B76fC57330788`

### Useful Links

- [Chainlink VRF Documentation](https://docs.chain.link/vrf/v2-5/overview)
- [Chainlink VRF Subscription Manager](https://vrf.chain.link)
- [Sepolia Etherscan](https://sepolia.etherscan.io)
- [Sepolia Faucet](https://sepoliafaucet.com)

## License

MIT License - See LICENSE file for details

## Support

For issues and questions:
- Check the troubleshooting section
- Review Chainlink VRF documentation
- Verify all prerequisites are met
- Test on testnet before mainnet deployment