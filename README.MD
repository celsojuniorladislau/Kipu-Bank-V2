# KipuBankV2

**An advanced multi-token decentralized bank with Chainlink oracle integration**

[![Solidity](https://img.shields.io/badge/Solidity-0.8.13-363636?logo=solidity)](https://soliditylang.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Foundry](https://img.shields.io/badge/Built%20with-Foundry-FFDB1C.svg)](https://book.getfoundry.sh/)

## 📋 Table of Contents

- [Overview](#overview)
- [Key Improvements from V1](#key-improvements-from-v1)
- [Architecture](#architecture)
- [Features](#features)
- [Technical Implementation](#technical-implementation)
- [Deployment](#deployment)
- [Interaction Guide](#interaction-guide)
- [Design Decisions](#design-decisions)
- [Security Considerations](#security-considerations)
- [Testing](#testing)
- [License](#license)

## 🎯 Overview

KipuBankV2 is a production-ready smart contract that extends the original KipuBank concept into a sophisticated multi-token banking system. It leverages Chainlink price oracles for real-time USD valuation, implements role-based access control, and supports both native ETH and multiple ERC-20 tokens.

**Deployed Contract (Sepolia Testnet):**  
`0x...` *(Update after deployment)*

**Verified on Etherscan:**  
[View on Sepolia Etherscan](https://sepolia.etherscan.io/address/0x...)

## 🚀 Key Improvements from V1

| Feature | V1 (KipuBank) | V2 (KipuBankV2) |
|---------|---------------|-----------------|
| **Token Support** | Native ETH only | ETH + Multiple ERC-20 tokens |
| **Access Control** | None | Role-based (OpenZeppelin AccessControl) |
| **Limits** | Fixed in Wei | Dynamic USD-based via Chainlink |
| **Accounting** | Wei-based | Unified USD accounting (6 decimals) |
| **Security** | Basic checks | ReentrancyGuard + SafeERC20 + CEI pattern |
| **Price Feeds** | None | Chainlink ETH/USD oracle |
| **Decimal Handling** | Single decimals | Multi-decimal conversion system |
| **Error Handling** | Custom errors | Comprehensive custom errors |
| **Events** | Basic | Detailed with USD values |
| **Admin Functions** | None | Token management + role-based admin |

## 🏗️ Architecture

### Component Overview

```
KipuBankV2
├── Access Control (OpenZeppelin)
│   ├── DEFAULT_ADMIN_ROLE
│   └── ADMIN_ROLE
├── Security (OpenZeppelin)
│   └── ReentrancyGuard
├── Token Management
│   ├── Native ETH (address(0))
│   └── ERC-20 Tokens (SafeERC20)
├── Oracle Integration
│   └── Chainlink ETH/USD Price Feed
└── Accounting System
    ├── Per-user balances (nested mapping)
    ├── USD-denominated limits
    └── Decimal conversion system
```

### Smart Contract Structure

```solidity
// Core Components
- Role-based access control
- Reentrancy protection
- Safe token transfers

// State Management
- Nested mappings: user => token => balance
- Supported tokens registry
- Global USD accounting

// Oracle Integration
- Chainlink price feed instance
- Real-time ETH/USD conversion
- Stale price protection
```

## ✨ Features

### 1. **Multi-Token Support**
- Native ETH deposits and withdrawals
- Multiple ERC-20 token support
- Admin-controlled token whitelist
- Per-token decimal handling

### 2. **Role-Based Access Control**
- `DEFAULT_ADMIN_ROLE`: Full contract control
- `ADMIN_ROLE`: Token management and configuration
- Granular permission system

### 3. **Chainlink Oracle Integration**
- Real-time ETH/USD price feeds
- Automatic USD conversion
- Stale price protection (1-hour threshold)
- 8-decimal price precision

### 4. **USD-Denominated Limits**
- Bank cap: Maximum total deposits in USD
- Withdrawal limit: $1,000 per transaction
- Dynamic adjustment based on real-time prices

### 5. **Advanced Accounting**
- Unified 6-decimal USD accounting (USDC standard)
- Multi-decimal token support (18 decimals for ETH, custom for ERC-20)
- Automatic decimal conversion
- Per-user, per-token balance tracking

### 6. **Enhanced Security**
- Checks-Effects-Interactions pattern
- ReentrancyGuard on all state-changing functions
- SafeERC20 for token transfers
- Comprehensive input validation
- Custom error messages

## 🔧 Technical Implementation

### Type Declarations

```solidity
// Constants
address public constant NATIVE_TOKEN = address(0);
bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
uint8 public constant ACCOUNTING_DECIMALS = 6;
uint256 public constant MAX_WITHDRAW_USD = 1000 * 10**6; // $1,000

// Oracle Instance
AggregatorV3Interface public immutable ethUsdPriceFeed;

// State Variables
uint256 public immutable bankCapUsd;
uint256 public totalDepositedUsd;
uint256 public totalWithdrawnUsd;

// Nested Mappings
mapping(address => mapping(address => uint256)) private balances;
mapping(address => uint8) public supportedTokens;
mapping(address => bool) public isTokenSupported;
```

### Decimal Conversion System

The contract implements a sophisticated decimal conversion system to handle tokens with different decimal places:

```solidity
function _convertDecimals(
    uint256 amount,
    uint8 fromDecimals,
    uint8 toDecimals
) internal pure returns (uint256)
```

**Example:**
- ETH (18 decimals) → USD (6 decimals)
- USDC (6 decimals) → USD (6 decimals)
- WBTC (8 decimals) → USD (6 decimals)

### USD Conversion with Chainlink

```solidity
function _convertToUsd(address token, uint256 amount) 
    internal view returns (uint256 valueUsd)
{
    if (token == NATIVE_TOKEN) {
        (uint256 ethPrice, uint8 priceDecimals) = getEthPrice();
        valueUsd = (amount * ethPrice * 10**ACCOUNTING_DECIMALS) / 
                   (10**tokenDecimals * 10**priceDecimals);
    } else {
        // For ERC-20 tokens: 1:1 USD conversion (simplified)
        valueUsd = _convertDecimals(amount, tokenDecimals, ACCOUNTING_DECIMALS);
    }
}
```

## 📦 Deployment

### Prerequisites

1. **Install Foundry:**
```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

2. **Clone Repository:**
```bash
git clone https://github.com/celsojuniorladislau/KipuBankV2.git
cd KipuBankV2
```

3. **Install Dependencies:**
```bash
forge install OpenZeppelin/openzeppelin-contracts
forge install smartcontractkit/chainlink
```

### Configuration

Create a `.env` file:

```bash
# Network RPC
SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY

# Private Key (NEVER commit this)
PRIVATE_KEY=your_private_key_here

# Etherscan API Key
ETHERSCAN_API_KEY=your_etherscan_api_key

# Chainlink Price Feed (Sepolia ETH/USD)
ETH_USD_PRICE_FEED=0x694AA1769357215DE4FAC081bf1f309aDC325306

# Bank Cap in USD (with 6 decimals)
BANK_CAP_USD=1000000000000  # $1,000,000
```

### Deploy to Sepolia

```bash
# Load environment variables
source .env

# Deploy contract
forge create --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  --verify \
  src/KipuBankV2.sol:KipuBankV2 \
  --constructor-args $ETH_USD_PRICE_FEED $BANK_CAP_USD
```

### Chainlink Price Feed Addresses

| Network | ETH/USD Address |
|---------|----------------|
| **Sepolia** | `0x694AA1769357215DE4FAC081bf1f309aDC325306` |
| **Ethereum Mainnet** | `0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419` |
| **Polygon** | `0xF9680D99D6C9589e2a93a78A04A279e509205945` |

## 📖 Interaction Guide

### Using Remix IDE

1. **Navigate to Remix:** https://remix.ethereum.org

2. **Connect MetaMask:**
   - Select "Injected Provider - MetaMask"
   - Switch to Sepolia network
   - Ensure you have test ETH

3. **Load Contract:**
   - Copy contract address
   - Use "At Address" button to load deployed contract

### Deposit ETH

```solidity
// Direct deposit
depositETH() payable
// Send ETH value in the transaction

// Or send directly to contract
// The receive() function will handle it
```

### Deposit ERC-20 Tokens

```solidity
// First approve the contract
IERC20(tokenAddress).approve(contractAddress, amount);

// Then deposit
depositToken(tokenAddress, amount)
```

### Withdraw Funds

```solidity
// Withdraw ETH
withdrawETH(amountInWei)

// Withdraw ERC-20
withdrawToken(tokenAddress, amount)
```

### Check Balance

```solidity
// Check your balance
getMyBalance(tokenAddress)  // Use address(0) for ETH

// Check any user's balance (public)
getBalance(userAddress, tokenAddress)
```

### Admin Functions

```solidity
// Add supported token (ADMIN_ROLE required)
addSupportedToken(tokenAddress, decimals)

// Remove supported token
removeSupportedToken(tokenAddress)
```

### View Functions

```solidity
// Get current ETH price
getEthPrice() returns (uint256 price, uint8 decimals)

// Check remaining capacity
getRemainingCapacity() returns (uint256)

// View bank statistics
totalDepositedUsd()
totalWithdrawnUsd()
depositCount()
withdrawalCount()
```

## 🎨 Design Decisions

### 1. **Why address(0) for Native ETH?**

**Decision:** Use `address(0)` to represent native ETH in the token system.

**Rationale:**
- Industry standard convention (Uniswap, Aave, Curve)
- Simplifies unified token handling
- Avoids need for wrapped ETH in basic operations
- Clear distinction from actual token addresses

**Trade-off:** Requires special handling in conversion logic, but cleaner API for users.

### 2. **Why 6 Decimals for Accounting?**

**Decision:** Use 6 decimals for internal USD accounting (USDC standard).

**Rationale:**
- USDC uses 6 decimals (most popular stablecoin)
- Sufficient precision for financial applications
- Reduces gas costs vs 18 decimals
- Standard for USD-pegged tokens

**Trade-off:** Requires conversion for ETH (18 decimals), but worth it for gas efficiency and standard compliance.

### 3. **Why Chainlink for Price Feeds?**

**Decision:** Integrate Chainlink Price Feeds for ETH/USD conversion.

**Rationale:**
- Industry-leading decentralized oracle network
- High reliability and security
- Regular updates and wide adoption
- Battle-tested in production DeFi

**Trade-off:** Dependency on external system, but mitigated by staleness checks and Chainlink's proven track record.

### 4. **Why Nested Mappings?**

**Decision:** Use `mapping(address => mapping(address => uint256))` for balances.

**Rationale:**
- O(1) lookup time for any user-token combination
- Gas-efficient for sparse data
- Scalable to any number of tokens/users
- Standard pattern in DeFi (Uniswap V2, Compound)

**Trade-off:** Cannot enumerate all users or all tokens for a user, but this aligns with privacy and gas efficiency goals.

### 5. **Why Role-Based Access Control?**

**Decision:** Implement OpenZeppelin's AccessControl instead of Ownable.

**Rationale:**
- Granular permission system
- Multiple administrators possible
- Role delegation without losing control
- Future-proof for complex governance

**Trade-off:** Slightly higher deployment gas cost, but dramatically better security and flexibility.

### 6. **Why $1,000 Withdrawal Limit?**

**Decision:** Set `MAX_WITHDRAW_USD` as constant at $1,000.

**Rationale:**
- Limits blast radius of compromised accounts
- Standard practice in financial applications
- Balance between usability and security
- USD-denominated (not affected by ETH volatility)

**Trade-off:** Power users may need multiple transactions, but security benefit outweighs inconvenience.

### 7. **Why Checks-Effects-Interactions?**

**Decision:** Strictly follow CEI pattern in all state-changing functions.

**Rationale:**
- Prevents reentrancy attacks
- Industry best practice since The DAO hack
- Combined with ReentrancyGuard for defense-in-depth
- Makes code easier to audit

**Example:**
```solidity
// ✅ CORRECT: Checks-Effects-Interactions
function withdraw(uint256 amount) external {
    // 1. CHECKS
    require(amount <= balance[msg.sender]);
    
    // 2. EFFECTS
    balance[msg.sender] -= amount;
    totalWithdrawn += amount;
    
    // 3. INTERACTIONS
    (bool success,) = msg.sender.call{value: amount}("");
    require(success);
}
```

## 🔒 Security Considerations

### Implemented Security Measures

1. **Reentrancy Protection:**
   - `nonReentrant` modifier on all state-changing functions
   - Checks-Effects-Interactions pattern
   - Safe token transfers

2. **Access Control:**
   - Role-based permissions
   - Critical functions restricted to ADMIN_ROLE
   - Immutable deployment parameters

3. **Input Validation:**
   - Zero amount checks
   - Balance verification before withdrawals
   - Token support verification
   - Constructor parameter validation

4. **Oracle Security:**
   - Staleness checks (1-hour threshold)
   - Positive price validation
   - Update timestamp verification

5. **Integer Safety:**
   - Solidity 0.8.x built-in overflow protection
   - Safe decimal conversions
   - Explicit type casting

### Known Limitations

1. **ERC-20 Price Feeds:**
   - Currently uses simplified 1:1 USD conversion for ERC-20 tokens
   - **Production:** Would require token-specific Chainlink price feeds
   - **Mitigation:** Only whitelist stablecoins or implement token oracles

2. **Withdrawal Limits:**
   - Per-transaction limit only
   - **Production:** Consider daily/weekly limits
   - **Mitigation:** Implement time-based rate limiting

3. **Emergency Withdrawals:**
   - No emergency withdrawal mechanism
   - **Production:** Consider pause functionality
   - **Mitigation:** Careful testing and auditing

## 🧪 Testing

### Run Tests

```bash
# Run all tests
forge test

# Run with verbosity
forge test -vvv

# Run specific test
forge test --match-test testDeposit

# Generate coverage report
forge coverage
```

### Test Categories

- **Unit Tests:** Individual function testing
- **Integration Tests:** Multi-function workflows
- **Security Tests:** Reentrancy, access control
- **Edge Cases:** Overflow, zero amounts, invalid inputs

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [OpenZeppelin](https://openzeppelin.com/) - Security libraries
- [Chainlink](https://chain.link/) - Decentralized oracle network
- [Foundry](https://book.getfoundry.sh/) - Development framework

## 📞 Contact

**Author:** Celso Junior Ladislau  
**GitHub:** [@celsojuniorladislau](https://github.com/celsojuniorladislau)  
**Project Link:** [https://github.com/celsojuniorladislau/KipuBankV2](https://github.com/celsojuniorladislau/KipuBankV2)

---

**Built with ❤️ for the blockchain community**