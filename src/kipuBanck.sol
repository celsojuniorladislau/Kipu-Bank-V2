// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

/**
 * @title KipuBankV2
 * @author Celso Junior Ladislau
 * @notice An advanced multi-token bank contract with Chainlink price feeds integration
 * @dev Implements role-based access control, multi-token support, and USD-denominated limits
 * 
 * Key improvements from V1:
 * - Role-based access control for administrative functions
 * - Support for multiple ERC-20 tokens alongside native ETH
 * - Chainlink oracle integration for ETH/USD price conversion
 * - Unified accounting in USDC decimals (6 decimals)
 * - Enhanced security with ReentrancyGuard and checks-effects-interactions
 * - Comprehensive event logging and custom errors
 */
contract KipuBankV2 is AccessControl, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ============ Type Declarations ============
    
    /// @notice Represents the native ETH token (address(0) convention)
    address public constant NATIVE_TOKEN = address(0);
    
    /// @notice Role identifier for bank administrators
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    
    /// @notice Standard decimals for internal accounting (USDC standard)
    uint8 public constant ACCOUNTING_DECIMALS = 6;
    
    /// @notice Maximum withdrawal limit per transaction in USD (with 6 decimals)
    uint256 public constant MAX_WITHDRAW_USD = 1000 * 10**6; // $1,000 USD
    
    // ============ State Variables ============
    
    /// @notice Chainlink ETH/USD price feed oracle instance
    AggregatorV3Interface public immutable ethUsdPriceFeed;
    
    /// @notice Maximum total deposits allowed in USD (with 6 decimals)
    uint256 public immutable bankCapUsd;
    
    /// @notice Total value deposited across all tokens in USD (6 decimals)
    uint256 public totalDepositedUsd;
    
    /// @notice Total value withdrawn across all tokens in USD (6 decimals)
    uint256 public totalWithdrawnUsd;
    
    /// @notice Counter for total deposit operations
    uint256 public depositCount;
    
    /// @notice Counter for total withdrawal operations
    uint256 public withdrawalCount;
    
    /// @notice Nested mapping: user address => token address => balance (in token's native decimals)
    mapping(address => mapping(address => uint256)) private balances;
    
    /// @notice Mapping of supported ERC20 tokens with their decimals
    mapping(address => uint8) public supportedTokens;
    
    /// @notice Tracks if a token is supported
    mapping(address => bool) public isTokenSupported;
    
    // ============ Events ============
    
    /**
     * @notice Emitted when a user deposits tokens
     * @param user Address of the depositor
     * @param token Address of the token (address(0) for ETH)
     * @param amount Amount deposited in token's native decimals
     * @param valueUsd Value in USD (6 decimals)
     */
    event Deposit(
        address indexed user,
        address indexed token,
        uint256 amount,
        uint256 valueUsd
    );
    
    /**
     * @notice Emitted when a user withdraws tokens
     * @param user Address of the withdrawer
     * @param token Address of the token (address(0) for ETH)
     * @param amount Amount withdrawn in token's native decimals
     * @param valueUsd Value in USD (6 decimals)
     */
    event Withdrawal(
        address indexed user,
        address indexed token,
        uint256 amount,
        uint256 valueUsd
    );
    
    /**
     * @notice Emitted when a new token is added to supported tokens
     * @param token Address of the token
     * @param decimals Decimals of the token
     */
    event TokenAdded(address indexed token, uint8 decimals);
    
    /**
     * @notice Emitted when a token is removed from supported tokens
     * @param token Address of the token
     */
    event TokenRemoved(address indexed token);
    
    /**
     * @notice Emitted when the bank cap is updated
     * @param newCapUsd New cap in USD (6 decimals)
     */
    event BankCapUpdated(uint256 newCapUsd);
    
    // ============ Custom Errors ============
    
    /// @notice Thrown when user tries to withdraw more than their balance
    error InsufficientBalance(uint256 available, uint256 requested);
    
    /// @notice Thrown when withdrawal exceeds the maximum allowed per transaction
    error ExceedsMaxWithdrawal(uint256 requestedUsd, uint256 maxUsd);
    
    /// @notice Thrown when deposit would exceed the bank's total capacity
    error ExceedsBankCap(uint256 currentUsd, uint256 attemptedUsd, uint256 capUsd);
    
    /// @notice Thrown when attempting to use an unsupported token
    error UnsupportedToken(address token);
    
    /// @notice Thrown when native ETH transfer fails
    error NativeTransferFailed(address to, uint256 amount);
    
    /// @notice Thrown when attempting to deposit zero amount
    error ZeroAmount();
    
    /// @notice Thrown when Chainlink price feed returns invalid data
    error InvalidPriceData();
    
    /// @notice Thrown when token is already supported
    error TokenAlreadySupported(address token);
    
    // ============ Constructor ============
    
    /**
     * @notice Initializes the KipuBankV2 contract
     * @param _ethUsdPriceFeed Address of Chainlink ETH/USD price feed
     * @param _bankCapUsd Maximum total deposits in USD (with 6 decimals)
     * @dev Grants DEFAULT_ADMIN_ROLE and ADMIN_ROLE to deployer
     * @dev Automatically adds native ETH as supported token
     */
    constructor(
        address _ethUsdPriceFeed,
        uint256 _bankCapUsd
    ) {
        require(_ethUsdPriceFeed != address(0), "Invalid price feed address");
        require(_bankCapUsd > 0, "Bank cap must be greater than zero");
        
        ethUsdPriceFeed = AggregatorV3Interface(_ethUsdPriceFeed);
        bankCapUsd = _bankCapUsd;
        
        // Grant roles to deployer
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
        
        // Add native ETH as supported token (18 decimals)
        supportedTokens[NATIVE_TOKEN] = 18;
        isTokenSupported[NATIVE_TOKEN] = true;
        
        emit TokenAdded(NATIVE_TOKEN, 18);
    }
    
    // ============ External Functions ============
    
    /**
     * @notice Deposits native ETH into the bank
     * @dev Uses Chainlink oracle to convert ETH to USD value
     */
    function depositETH() external payable nonReentrant {
        if (msg.value == 0) revert ZeroAmount();
        
        uint256 valueUsd = _convertToUsd(NATIVE_TOKEN, msg.value);
        
        // Checks
        if (totalDepositedUsd + valueUsd > bankCapUsd) {
            revert ExceedsBankCap(totalDepositedUsd, valueUsd, bankCapUsd);
        }
        
        // Effects
        balances[msg.sender][NATIVE_TOKEN] += msg.value;
        totalDepositedUsd += valueUsd;
        depositCount++;
        
        emit Deposit(msg.sender, NATIVE_TOKEN, msg.value, valueUsd);
    }
    
    /**
     * @notice Deposits ERC20 tokens into the bank
     * @param token Address of the ERC20 token
     * @param amount Amount to deposit in token's native decimals
     */
    function depositToken(address token, uint256 amount) external nonReentrant {
        if (amount == 0) revert ZeroAmount();
        if (!isTokenSupported[token] || token == NATIVE_TOKEN) {
            revert UnsupportedToken(token);
        }
        
        uint256 valueUsd = _convertToUsd(token, amount);
        
        // Checks
        if (totalDepositedUsd + valueUsd > bankCapUsd) {
            revert ExceedsBankCap(totalDepositedUsd, valueUsd, bankCapUsd);
        }
        
        // Effects
        balances[msg.sender][token] += amount;
        totalDepositedUsd += valueUsd;
        depositCount++;
        
        // Interactions
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        
        emit Deposit(msg.sender, token, amount, valueUsd);
    }
    
    /**
     * @notice Withdraws native ETH from the bank
     * @param amount Amount to withdraw in wei
     * @dev Enforces maximum withdrawal limit in USD
     */
    function withdrawETH(uint256 amount) external nonReentrant {
        if (amount == 0) revert ZeroAmount();
        
        uint256 userBalance = balances[msg.sender][NATIVE_TOKEN];
        if (amount > userBalance) {
            revert InsufficientBalance(userBalance, amount);
        }
        
        uint256 valueUsd = _convertToUsd(NATIVE_TOKEN, amount);
        if (valueUsd > MAX_WITHDRAW_USD) {
            revert ExceedsMaxWithdrawal(valueUsd, MAX_WITHDRAW_USD);
        }
        
        // Effects
        balances[msg.sender][NATIVE_TOKEN] -= amount;
        totalWithdrawnUsd += valueUsd;
        withdrawalCount++;
        
        emit Withdrawal(msg.sender, NATIVE_TOKEN, amount, valueUsd);
        
        // Interactions
        (bool success, ) = payable(msg.sender).call{value: amount}("");
        if (!success) revert NativeTransferFailed(msg.sender, amount);
    }
    
    /**
     * @notice Withdraws ERC20 tokens from the bank
     * @param token Address of the ERC20 token
     * @param amount Amount to withdraw in token's native decimals
     */
    function withdrawToken(address token, uint256 amount) external nonReentrant {
        if (amount == 0) revert ZeroAmount();
        if (!isTokenSupported[token] || token == NATIVE_TOKEN) {
            revert UnsupportedToken(token);
        }
        
        uint256 userBalance = balances[msg.sender][token];
        if (amount > userBalance) {
            revert InsufficientBalance(userBalance, amount);
        }
        
        uint256 valueUsd = _convertToUsd(token, amount);
        if (valueUsd > MAX_WITHDRAW_USD) {
            revert ExceedsMaxWithdrawal(valueUsd, MAX_WITHDRAW_USD);
        }
        
        // Effects
        balances[msg.sender][token] -= amount;
        totalWithdrawnUsd += valueUsd;
        withdrawalCount++;
        
        emit Withdrawal(msg.sender, token, amount, valueUsd);
        
        // Interactions
        IERC20(token).safeTransfer(msg.sender, amount);
    }
    
    // ============ Admin Functions ============
    
    /**
     * @notice Adds a new ERC20 token to supported tokens list
     * @param token Address of the token to add
     * @param decimals Decimals of the token
     * @dev Only callable by ADMIN_ROLE
     */
    function addSupportedToken(address token, uint8 decimals) 
        external 
        onlyRole(ADMIN_ROLE) 
    {
        require(token != address(0), "Invalid token address");
        require(token != NATIVE_TOKEN, "Cannot add native token");
        if (isTokenSupported[token]) revert TokenAlreadySupported(token);
        
        supportedTokens[token] = decimals;
        isTokenSupported[token] = true;
        
        emit TokenAdded(token, decimals);
    }
    
    /**
     * @notice Removes an ERC20 token from supported tokens list
     * @param token Address of the token to remove
     * @dev Only callable by ADMIN_ROLE
     */
    function removeSupportedToken(address token) 
        external 
        onlyRole(ADMIN_ROLE) 
    {
        require(token != NATIVE_TOKEN, "Cannot remove native token");
        if (!isTokenSupported[token]) revert UnsupportedToken(token);
        
        delete supportedTokens[token];
        isTokenSupported[token] = false;
        
        emit TokenRemoved(token);
    }
    
    // ============ View Functions ============
    
    /**
     * @notice Gets the balance of a user for a specific token
     * @param user Address of the user
     * @param token Address of the token (address(0) for ETH)
     * @return Balance in token's native decimals
     */
    function getBalance(address user, address token) 
        external 
        view 
        returns (uint256) 
    {
        return balances[user][token];
    }
    
    /**
     * @notice Gets the caller's balance for a specific token
     * @param token Address of the token (address(0) for ETH)
     * @return Balance in token's native decimals
     */
    function getMyBalance(address token) external view returns (uint256) {
        return balances[msg.sender][token];
    }
    
    /**
     * @notice Gets the current ETH price in USD from Chainlink
     * @return price Price with 8 decimals
     * @return decimals Decimals of the price (always 8)
     */
    function getEthPrice() public view returns (uint256 price, uint8 decimals) {
        (
            ,
            int256 answer,
            ,
            uint256 updatedAt,
            
        ) = ethUsdPriceFeed.latestRoundData();
        
        require(answer > 0, "Invalid price");
        require(updatedAt > 0, "Price not updated");
        require(block.timestamp - updatedAt < 3600, "Price too stale");
        
        return (uint256(answer), ethUsdPriceFeed.decimals());
    }
    
    /**
     * @notice Gets remaining capacity before hitting bank cap
     * @return Remaining capacity in USD (6 decimals)
     */
    function getRemainingCapacity() external view returns (uint256) {
        if (totalDepositedUsd >= bankCapUsd) return 0;
        return bankCapUsd - totalDepositedUsd;
    }
    
    // ============ Internal Functions ============
    
    /**
     * @notice Converts token amount to USD value with 6 decimals
     * @param token Address of the token
     * @param amount Amount in token's native decimals
     * @return valueUsd Value in USD with 6 decimals
     * @dev For ETH: uses Chainlink price feed
     * @dev For other tokens: simplified 1:1 USD conversion (would need token-specific oracles in production)
     */
    function _convertToUsd(address token, uint256 amount) 
        internal 
        view 
        returns (uint256 valueUsd) 
    {
        uint8 tokenDecimals = supportedTokens[token];
        
        if (token == NATIVE_TOKEN) {
            // Get ETH price from Chainlink
            (uint256 ethPrice, uint8 priceDecimals) = getEthPrice();
            
            // Convert: (amount * ethPrice) / (10^tokenDecimals) * (10^ACCOUNTING_DECIMALS) / (10^priceDecimals)
            // Simplified: (amount * ethPrice * 10^ACCOUNTING_DECIMALS) / (10^tokenDecimals * 10^priceDecimals)
            valueUsd = (amount * ethPrice * 10**ACCOUNTING_DECIMALS) / 
                       (10**tokenDecimals * 10**priceDecimals);
        } else {
            // For stablecoins/ERC20: simplified 1:1 conversion
            // In production, would use token-specific Chainlink feeds
            valueUsd = _convertDecimals(amount, tokenDecimals, ACCOUNTING_DECIMALS);
        }
        
        return valueUsd;
    }
    
    /**
     * @notice Converts amount from one decimal precision to another
     * @param amount Amount to convert
     * @param fromDecimals Source decimals
     * @param toDecimals Target decimals
     * @return Converted amount
     */
    function _convertDecimals(
        uint256 amount,
        uint8 fromDecimals,
        uint8 toDecimals
    ) internal pure returns (uint256) {
        if (fromDecimals == toDecimals) {
            return amount;
        } else if (fromDecimals > toDecimals) {
            return amount / (10**(fromDecimals - toDecimals));
        } else {
            return amount * (10**(toDecimals - fromDecimals));
        }
    }
    
    // ============ Receive Function ============
    
    /**
     * @notice Allows contract to receive ETH
     * @dev Automatically deposits received ETH for the sender
     */
    receive() external payable {
        if (msg.value > 0) {
            uint256 valueUsd = _convertToUsd(NATIVE_TOKEN, msg.value);
            
            if (totalDepositedUsd + valueUsd <= bankCapUsd) {
                balances[msg.sender][NATIVE_TOKEN] += msg.value;
                totalDepositedUsd += valueUsd;
                depositCount++;
                
                emit Deposit(msg.sender, NATIVE_TOKEN, msg.value, valueUsd);
            } else {
                revert ExceedsBankCap(totalDepositedUsd, valueUsd, bankCapUsd);
            }
        }
    }
}