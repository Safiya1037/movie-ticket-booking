# Movie Ticket Booking System

Backend for booking movie seats without double booking.

## Tech stack
Java, Spring Boot, JDBC, PostgreSQL

## Features
- View available seats for a show
- Book and cancel seats
- Row-level locking (FOR UPDATE) to prevent double booking
- SQL reports: revenue, occupancy, user spending rank

## APIs
- GET /shows/{showId}/seats
- POST /bookings?userId=1&showId=1&seat=B1
- DELETE /bookings/{id}

## Performance test
Search on a 1 million row test table:
490 ms without an index, 1.46 ms with an index.

## Setup
1. Create a PostgreSQL database named ticket_booking.
2. Run the SQL scripts.
3. Set your database username and password in application.properties.
4. Run the Spring Boot app.