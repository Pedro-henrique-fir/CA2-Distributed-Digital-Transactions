// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract TaxiBooking {

    address public owner;

    enum Status { 
        Requested,
        Accepted,
        InProgress,
        Completed,
        Cancelled
    }

    struct Booking {
        address passenger;
        address driver;
        string pickup;
        string destination;
        uint256 fare;
        Status status;
    }

    mapping(uint256 => Booking) public bookings;      
    uint256 public bookingCount;                      
    mapping(address => bool) public registeredDrivers; 

    event DriverRegistered(address driver);
    event BookingRequested(address passenger, uint256 bookingId, string pickup, string destination);
    event BookingAccepted(address driver, uint256 bookingId, uint256 fare);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only the owner can perform this action.");
        _; 
    }

    constructor() {
        owner = msg.sender; 
    }

    function registerDriver(address _driver) public onlyOwner {
        require(_driver != address(0), "Invalid driver address.");
        require(!registeredDrivers[_driver], "Driver already registered.");
        registeredDrivers[_driver] = true;
        emit DriverRegistered(_driver);
    }

    function requestBooking(string memory _pickup, string memory _destination) public {
        require(bytes(_pickup).length > 0 && bytes(_destination).length > 0, "Pickup and destination are required.");

        bookings[bookingCount] = Booking(msg.sender, address(0), _pickup, _destination, 0, Status.Requested);
        emit BookingRequested(msg.sender, bookingCount, _pickup, _destination); 
        bookingCount++; 
    }

    
    function acceptBooking(uint256 _bookingId, uint256 _fare) public {
        require(_bookingId < bookingCount, "Invalid booking ID.");
        require(bookings[_bookingId].status == Status.Requested, "Booking is not in the right state.");
        require(registeredDrivers[msg.sender], "Only registered drivers can accept.");
        require(msg.sender != bookings[_bookingId].passenger, "Passenger cannot be the driver.");
        require(_fare > 0, "Fare must be more than 0.");

        bookings[_bookingId].driver = msg.sender;
        bookings[_bookingId].fare = _fare;
        bookings[_bookingId].status = Status.Accepted;
        emit BookingAccepted(msg.sender, _bookingId, _fare);

    }

    
    function getBookingDetails(uint256 _bookingId) public view returns (address passenger, address driver, uint256 fare, Status status){
        require(_bookingId < bookingCount, "Invalid booking ID.");
        Booking storage booking = bookings[_bookingId]; 
        return (booking.passenger, booking.driver, booking.fare, booking.status);

    }

    
    function getBalance() public view returns (uint256) {
        return address(this).balance;

    }



}

