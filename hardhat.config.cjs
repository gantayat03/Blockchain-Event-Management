// This is the CommonJS format
require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config(); // Use require for dotenv as well

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  solidity: "0.8.20", // Matched to our contracts
  networks: {
    // This is the configuration for deploying to a real test network
    sepolia: {
      // Your Sepolia RPC URL from Infura or Alchemy
      url: process.env.SEPOLIA_RPC_URL || "",
      
      // The private key of the wallet you will use to deploy
      // DO NOT hardcode it here. We use the .env file
      accounts: [process.env.PRIVATE_KEY || ""],
    },
  },
};