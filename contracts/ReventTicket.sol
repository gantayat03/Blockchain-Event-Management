// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// IMPORT THE CORRECT CONTRACT: ERC721URIStorage handles metadata
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ReventTicket
 * @dev This is the ERC721 (NFT) contract for event tickets.
 * We use ERC721URIStorage to be able to store the metadata URI.
 * Only the EventManager contract should be allowed to mint new tickets.
 */
// INHERIT FROM ERC721URIStorage (not ERC721)
contract ReventTicket is ERC721URIStorage, Ownable {
    
    uint256 private _tokenCounter;
    mapping(uint256 => uint256) public ticketToEvent;

    // The constructor calls ALL base constructors
    constructor() 
        ERC721("Revent Ticket", "REVTK") // This calls the ERC721 constructor
        Ownable(msg.sender)             // This calls the Ownable constructor
    {
    }

    /**
     * @dev Mints a new ticket (NFT) for a user.
     * This function should ONLY be callable by the EventManager contract.
     * We've made this contract "Ownable" so we can transfer ownership
     * to the EventManager, making it the only one who can mint.
     * @param _to The user's address to send the ticket to.
     * @param _eventId The on-chain ID of the event this ticket is for.
     * @param _tokenURI The metadata URL (e.g., "ipfs://...")
     * @return The new ticket's ID.
     */
    function mintTicket(
        address _to,
        uint256 _eventId,
        string memory _tokenURI
    ) public onlyOwner returns (uint256) {
        
        // This is the new, simple way to increment the counter
        uint256 newTicketId = _tokenCounter;
        _tokenCounter++;
        
        // 1. Create the new NFT and assign it to the user
        _safeMint(_to, newTicketId);
        
        // 2. Set the metadata URI for the NFT
        // This function NOW EXISTS because we are using ERC721URIStorage.
        _setTokenURI(newTicketId, _tokenURI);
        
        // 3. Link the ticket to the event
        ticketToEvent[newTicketId] = _eventId;
        
        return newTicketId;
    }

    //
    // NO OTHER FUNCTIONS NEEDED
    //
}

