// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./ReventTicket.sol"; // Import the NFT contract

// This is the correct, updated path for ReentrancyGuard
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title EventManager
 * @dev This is the main contract that handles event creation and ticket sales.
 * It interacts with the ReventToken (ERC20) and ReventTicket (ERC721) contracts.
 * It is "Ownable" so an admin can set organizer roles.
 * It uses "ReentrancyGuard" to prevent attacks on the buyTicket function.
 */
contract EventManager is Ownable(msg.sender), ReentrancyGuard {
    // --- State Variables ---

    // Struct to store event details
    struct Event {
        uint256 eventId; // The on-chain ID
        address organizer; // The wallet of the event organizer
        string name; // Event name (off-chain metadata might be better for this)
        uint256 price; // Price in the smallest unit of ReventToken
        uint256 totalTickets; // Total number of tickets available
        uint256 ticketsSold; // Counter for tickets sold
        string tokenURI; // The metadata URI for the NFT tickets
        bool exists; // Flag to check if an event exists
    }

    // The address of the ReventToken (ERC20) contract
    IERC20 public reventToken;
    
    // The address of the ReventTicket (ERC721) contract
    ReventTicket public reventTicket;

    // Counter to create new event IDs
    uint256 private _eventCounter;

    // Mapping from the on-chain eventId to the Event struct
    mapping(uint256 => Event) public events;

    // Mapping to store which addresses are approved organizers
    mapping(address => bool) public isOrganizer;

    // --- Events ---

    event EventCreated(
        uint256 indexed eventId,
        address indexed organizer,
        string name,
        uint256 price,
        uint256 totalTickets
    );
    event TicketSold(
        uint256 indexed eventId,
        address indexed buyer,
        uint256 ticketId
    );
    event OrganizerRoleGranted(address indexed account);
    event OrganizerRoleRevoked(address indexed account);

    // --- Modifiers ---

    /**
     * @dev Modifier to restrict a function to only be callable by
     * addresses with the organizer role.
     */
    modifier onlyOrganizer() {
        require(isOrganizer[msg.sender], "Caller is not an organizer");
        _;
    }

    // --- Constructor ---

    /**
     * @param _tokenAddress The address of the deployed ReventToken (ERC20)
     * @param _ticketAddress The address of the deployed ReventTicket (ERC721)
     */
    constructor(address _tokenAddress, address _ticketAddress) {
        reventToken = IERC20(_tokenAddress);
        reventTicket = ReventTicket(_ticketAddress);
    }

    // --- Admin Functions (Owner-only) ---

    /**
     * @dev Grants the organizer role to a given address.
     * Only the contract owner (admin) can call this.
     * This syncs with the backend's "promoteToOrganizer" function.
     */
    function grantOrganizerRole(address _account) public onlyOwner {
        isOrganizer[_account] = true;
        emit OrganizerRoleGranted(_account);
    }

    /**
     * @dev Revokes the organizer role from a given address.
     * Only the contract owner (admin) can call this.
     */
    function revokeOrganizerRole(address _account) public onlyOwner {
        isOrganizer[_account] = false;
        emit OrganizerRoleRevoked(_account);
    }

    // --- Organizer Functions ---

    /**
     * @dev Creates a new event on the blockchain.
     * Only approved organizers can call this.
     * @param _name The name of the event
     * @param _price The ticket price (in $EVT)
     * @param _totalTickets The total number of tickets available
     * @param _tokenURI The metadata URI for the event's tickets (e.g., "api.revent.com/metadata/1")
     */
    function createEvent(
        string memory _name,
        uint256 _price,
        uint256 _totalTickets,
        string memory _tokenURI
    ) public onlyOrganizer {
        require(_price > 0, "Price must be greater than 0");
        require(_totalTickets > 0, "Must have at least one ticket");

        uint256 newEventId = _eventCounter;
        _eventCounter++;

        events[newEventId] = Event({
            eventId: newEventId,
            organizer: msg.sender,
            name: _name,
            price: _price,
            totalTickets: _totalTickets,
            ticketsSold: 0,
            tokenURI: _tokenURI,
            exists: true
        });

        emit EventCreated(
            newEventId,
            msg.sender,
            _name,
            _price,
            _totalTickets
        );
    }

    // --- Public Functions (Attendee) ---

    /**
     * @dev Buys a ticket for a specific event.
     * This function performs the following steps:
     * 1. Checks that the event is valid and has tickets left.
     * 2. Uses `nonReentrant` guard to prevent re-entrancy attacks.
     * 3. Transfers the $EVT tokens from the buyer to this contract.
     * 4. Mints a new ReventTicket (NFT) and sends it to the buyer.
     * 5. Transfers the collected $EVT tokens to the event organizer.
     *
     * IMPORTANT: The user must have *first* called `approve()` on the
     * ReventToken contract, approving this EventManager contract
     * to spend at least `_price` tokens.
     */
    function buyTicket(uint256 _eventId) public nonReentrant {
        Event storage boughtEvent = events[_eventId];

        // --- Checks ---
        require(boughtEvent.exists, "Event does not exist");
        require(
            boughtEvent.ticketsSold < boughtEvent.totalTickets,
            "Event is sold out"
        );

        uint256 ticketPrice = boughtEvent.price;
        address organizer = boughtEvent.organizer;

        // --- Effects ---
        boughtEvent.ticketsSold++; // Mark as sold *before* external calls

        // --- Interactions ---

        // 1. Pull $EVT tokens from the buyer
        // (Requires buyer to have run `approve()` first)
        bool sent = reventToken.transferFrom(
            msg.sender,
            address(this),
            ticketPrice
        );
        require(sent, "Token transfer failed");

        // 2. Mint the NFT ticket and send it to the buyer
        uint256 newTicketId = reventTicket.mintTicket(
            msg.sender,
            _eventId,
            boughtEvent.tokenURI
        );

        // 3. Send the $EVT tokens from this contract to the organizer
        bool paid = reventToken.transfer(organizer, ticketPrice);
        require(paid, "Payment to organizer failed");

        emit TicketSold(_eventId, msg.sender, newTicketId);
    }

    // --- View Functions ---

    /**
     * @dev Gets the details for a specific event.
     */
    function getEvent(uint256 _eventId)
        public
        view
        returns (
            uint256,
            address,
            string memory,
            uint256,
            uint256,
            uint256,
            bool
        )
    {
        Event storage evt = events[_eventId];
        require(evt.exists, "Event does not exist");
        return (
            evt.eventId,
            evt.organizer,
            evt.name,
            evt.price,
            evt.totalTickets,
            evt.ticketsSold,
            evt.exists
        );
    }
}