// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import "../src/KipuBankV2.sol";

/**
 * @title DeployKipuBankV2
 * @notice Deployment script for KipuBankV2 contract
 * @dev Usage: forge script script/Deploy.s.sol:DeployKipuBankV2 --rpc-url $SEPOLIA_RPC_URL --broadcast --verify
 */
contract DeployKipuBankV2 is Script {
    // Chainlink ETH/USD Price Feed addresses
    address constant SEPOLIA_ETH_USD = 0x694AA1769357215DE4FAC081bf1f309aDC325306;
    address constant MAINNET_ETH_USD = 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419;
    
    // Default bank cap: $1,000,000 USD (with 6 decimals)
    uint256 constant DEFAULT_BANK_CAP = 1_000_000 * 10**6;
    
    function run() external {
        // Read deployment parameters from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address priceFeedAddress = vm.envOr("ETH_USD_PRICE_FEED", SEPOLIA_ETH_USD);
        uint256 bankCapUsd = vm.envOr("BANK_CAP_USD", DEFAULT_BANK_CAP);
        
        // Log deployment parameters
        console.log("====================================");
        console.log("Deploying KipuBankV2");
        console.log("====================================");
        console.log("Price Feed:", priceFeedAddress);
        console.log("Bank Cap USD:", bankCapUsd);
        console.log("Max Withdraw USD:", 1000 * 10**6); // $1,000
        console.log("====================================");
        
        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy KipuBankV2
        KipuBankV2 bank = new KipuBankV2(
            priceFeedAddress,
            bankCapUsd
        );
        
        // Stop broadcasting
        vm.stopBroadcast();
        
        // Log deployment results
        console.log("====================================");
        console.log("Deployment Successful!");
        console.log("====================================");
        console.log("Contract Address:", address(bank));
        console.log("Deployer:", vm.addr(deployerPrivateKey));
        console.log("====================================");
        console.log("");
        console.log("Next steps:");
        console.log("1. Verify contract on Etherscan");
        console.log("2. Add supported ERC-20 tokens (if needed)");
        console.log("3. Test deposit and withdrawal functions");
        console.log("====================================");
    }
}

/**
 * @title DeployWithTestTokens
 * @notice Deploys KipuBankV2 and adds test tokens for demonstration
 */
contract DeployWithTestTokens is Script {
    address constant SEPOLIA_ETH_USD = 0x694AA1769357215DE4FAC081bf1f309aDC325306;
    uint256 constant DEFAULT_BANK_CAP = 1_000_000 * 10**6;
    
    // Common test token addresses on Sepolia
    address constant SEPOLIA_USDC = 0x94a9D9AC8a22534E3FaCa9F4e7F2E2cf85d5E4C8; // Example
    address constant SEPOLIA_DAI = 0xFF34B3d4Aee8ddCd6F9AFFFB6Fe49bD371b8a357;  // Example
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address priceFeedAddress = vm.envOr("ETH_USD_PRICE_FEED", SEPOLIA_ETH_USD);
        uint256 bankCapUsd = vm.envOr("BANK_CAP_USD", DEFAULT_BANK_CAP);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy main contract
        KipuBankV2 bank = new KipuBankV2(
            priceFeedAddress,
            bankCapUsd
        );
        
        console.log("KipuBankV2 deployed at:", address(bank));
        
        // Add USDC (6 decimals) as supported token
        // Note: These are example addresses, replace with actual test token addresses
        try bank.addSupportedToken(SEPOLIA_USDC, 6) {
            console.log("USDC added as supported token");
        } catch {
            console.log("Could not add USDC (may not exist on this network)");
        }
        
        // Add DAI (18 decimals) as supported token
        try bank.addSupportedToken(SEPOLIA_DAI, 18) {
            console.log("DAI added as supported token");
        } catch {
            console.log("Could not add DAI (may not exist on this network)");
        }
        
        vm.stopBroadcast();
        
        console.log("====================================");
        console.log("Deployment Complete!");
        console.log("Contract:", address(bank));
        console.log("====================================");
    }
}