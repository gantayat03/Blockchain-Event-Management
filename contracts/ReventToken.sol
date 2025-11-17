// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ReventToken
 * @dev The ERC20 token for the Revent platform, referred to as $EVT.
 * The contract owner (admin) can mint new tokens.
 */
contract ReventToken is ERC20, Ownable {
    
    // Mapping to track faucet claims (1 per 24 hours)
    mapping(address => uint256) private _faucetCooldown;

    constructor(address initialOwner)
        ERC20("Revent Token", "EVT")
        Ownable(initialOwner)
    {
        // Mint an initial supply of 1 million tokens to the contract deployer (admin)
        _mint(msg.sender, 1_000_000 * 10**decimals());
    }

    /**
     * @dev Creates `amount` new tokens and assigns them to `to`.
     * Can only be called by the owner (admin).
     */
    function mint(address to, uint256 amount) public onlyOwner {
        _mint(to, amount);
    }

    /**
     * @dev A public faucet for demo purposes.
     * Allows any user to claim 100 $EVT once every 24 hours.
     * This fulfills the "mining" requirement for your presentation.
     */
    function claimDemoTokens() public {
        require(block.timestamp > _faucetCooldown[msg.sender] + 1 days, "Faucet cooldown: 24 hours");
        
        _faucetCooldown[msg.sender] = block.timestamp;
        _mint(msg.sender, 100 * 10**decimals());
    }
}
