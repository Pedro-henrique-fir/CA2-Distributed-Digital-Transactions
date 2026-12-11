// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract TaxiBooking {

    address public owner;

    enum Status { 
        Requested,
        Accepted,
        Paid,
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
    event PaymentReceived(address passenger, uint256 bookingId, uint256 amount);
    event PriceRejected(address passenger, uint256 bookingId);
    event JourneyStarted(address driver, uint256 bookingId);
    event JourneyCompleted(address passenger, uint256 bookingId);
    event FareReleased(address driver, uint256 bookingId, uint256 amount);
    event BookingCancelled(address passenger, uint256 bookingId);
    event RefundIssued(address passenger, uint256 bookingId, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only the owner can perform this action.");
        _; 
    }

    modifier bookingExists(uint256 _bookingId) {
        require(_bookingId < bookingCount, "Invalid booking ID.");
        _;
    }

    modifier onlyPassenger(uint256 _bookingId) {
        require(msg.sender == bookings[_bookingId].passenger, "Only the passenger of this booking can do this.");
        _;
    }

    modifier onlyDriver(uint256 _bookingId) {
        require(msg.sender == bookings[_bookingId].driver, "Only the driver of this booking can do this.");
        _;
    }

    modifier inStatus(uint256 _bookingId, Status _status) {
        require(bookings[_bookingId].status == _status, "Booking is not in the right state.");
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

    
    function acceptBooking(uint256 _bookingId, uint256 _fare) public bookingExists(_bookingId) inStatus(_bookingId, Status.Requested) {
        require(registeredDrivers[msg.sender], "Only registered drivers can accept.");
        require(msg.sender != bookings[_bookingId].passenger, "Passenger cannot be the driver.");
        require(_fare > 0, "Fare must be more than 0.");

        bookings[_bookingId].driver = msg.sender;
        bookings[_bookingId].fare = _fare;
        bookings[_bookingId].status = Status.Accepted;
        emit BookingAccepted(msg.sender, _bookingId, _fare);
    }

    function payFare(uint256 _bookingId) public payable bookingExists(_bookingId) onlyPassenger(_bookingId) inStatus(_bookingId, Status.Accepted) {
        require(msg.value == bookings[_bookingId].fare, "Incorrect payment amount.");

        bookings[_bookingId].status = Status.Paid;
        emit PaymentReceived(msg.sender, _bookingId, msg.value);
    }

    function rejectPrice(uint256 _bookingId) public bookingExists(_bookingId) onlyPassenger(_bookingId) inStatus(_bookingId, Status.Accepted) {
        bookings[_bookingId].status = Status.Cancelled;
        emit PriceRejected(msg.sender, _bookingId);
    }

    function startJourney(uint256 _bookingId) public bookingExists(_bookingId) onlyDriver(_bookingId) inStatus(_bookingId, Status.Paid) {
        bookings[_bookingId].status = Status.InProgress;
        emit JourneyStarted(msg.sender, _bookingId);
    }

    function completeJourney(uint256 _bookingId) public bookingExists(_bookingId) onlyPassenger(_bookingId) inStatus(_bookingId, Status.InProgress) {
        Booking storage booking = bookings[_bookingId];

        booking.status = Status.Completed;
        emit JourneyCompleted(msg.sender, _bookingId);

        (bool sent, ) = payable(booking.driver).call{value: booking.fare}("");
        require(sent, "Payment to driver failed.");
        emit FareReleased(booking.driver, _bookingId, booking.fare);
    }

    function cancelBooking(uint256 _bookingId) public bookingExists(_bookingId) onlyPassenger(_bookingId) {
        Booking storage booking = bookings[_bookingId];
        require(booking.status == Status.Requested || booking.status == Status.Accepted || booking.status == Status.Paid, "Booking can no longer be cancelled.");
        bool wasPaid = booking.status == Status.Paid;  

        booking.status = Status.Cancelled;
        emit BookingCancelled(msg.sender, _bookingId);

        if (wasPaid) {
            (bool sent, ) = payable(booking.passenger).call{value: booking.fare}("");
            require(sent, "Refund failed.");
            emit RefundIssued(booking.passenger, _bookingId, booking.fare);
        }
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

