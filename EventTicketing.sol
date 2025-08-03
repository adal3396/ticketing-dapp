// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract EventTicketing {
    
    struct Event {
        string name;
        uint date;
        uint price;
        uint ticketCount;
        uint ticketsSold;
        address payable organizer;
    }

    uint public nextEventId;
    mapping(uint => Event) public events;
    mapping(uint => mapping(address => uint)) public tickets;

    event EventCreated(uint indexed eventId, string name, address indexed organizer);
    event TicketBought(uint indexed eventId, address indexed buyer, uint quantity);
    event FundsWithdrawn(uint indexed eventId, uint amount);

    modifier eventExists(uint eventId) {
        require(eventId < nextEventId, "Event does not exist");
        _;
    }

    modifier onlyOrganizer(uint eventId) {
        require(msg.sender == events[eventId].organizer, "Only organizer can call this");
        _;
    }

    function createEvent(
        string calldata name,
        uint date,
        uint price,
        uint ticketCount
    ) external {
        require(date > block.timestamp, "Date must be in future");
        require(ticketCount > 0, "Must have at least one ticket");

        events[nextEventId] = Event({
            name: name,
            date: date,
            price: price,
            ticketCount: ticketCount,
            ticketsSold: 0,
            organizer: payable(msg.sender)
        });

        emit EventCreated(nextEventId, name, msg.sender);
        nextEventId++;
    }

    function buyTicket(uint eventId, uint quantity) external payable eventExists(eventId) {
        Event storage _event = events[eventId];

        require(block.timestamp < _event.date, "Event already occurred");
        require(_event.ticketsSold + quantity <= _event.ticketCount, "Not enough tickets available");
        require(msg.value == _event.price * quantity, "Incorrect Ether amount");

        _event.ticketsSold += quantity;
        tickets[eventId][msg.sender] += quantity;

        emit TicketBought(eventId, msg.sender, quantity);
    }

    function getMyTickets(uint eventId) external view eventExists(eventId) returns (uint) {
        return tickets[eventId][msg.sender];
    }

    function withdrawFunds(uint eventId) external eventExists(eventId) onlyOrganizer(eventId) {
        Event storage _event = events[eventId];
        require(block.timestamp > _event.date, "Event not completed yet");

        uint balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");

        _event.organizer.transfer(balance);
        emit FundsWithdrawn(eventId, balance);
    }

    function getEventDetails(uint eventId) external view eventExists(eventId) returns (
        string memory name,
        uint date,
        uint price,
        uint ticketCount,
        uint ticketsSold,
        address organizer
    ) {
        Event storage e = events[eventId];
        return (e.name, e.date, e.price, e.ticketCount, e.ticketsSold, e.organizer);
    }
}
