package com.example.ticketbooking;

import java.util.List;
import java.util.Map;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
public class BookingController {

    private final JdbcTemplate jdbc;

    public BookingController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @GetMapping("/shows/{showId}/seats")
    public List<Map<String, Object>> availableSeats(@PathVariable("showId") int showId) {
        return jdbc.queryForList("""
            SELECT s.seat_number
            FROM show_seats ss
            JOIN seats s ON s.seat_id = ss.seat_id
            WHERE ss.show_id = ? AND ss.booking_id IS NULL
            ORDER BY s.seat_number
            """, showId);
    }

    @PostMapping("/bookings")
    public Integer book(@RequestParam("userId") int userId,
                        @RequestParam("showId") int showId,
                        @RequestParam("seat") String seat) {
        try {
            return jdbc.queryForObject("SELECT book_seat(?, ?, ?)",
                    Integer.class, userId, showId, seat);
        } catch (DataAccessException e) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Booking failed");
        }
    }

    @DeleteMapping("/bookings/{id}")
    public String cancel(@PathVariable("id") int id) {
        jdbc.queryForList("SELECT cancel_booking(?)", id);
        return "Cancelled booking " + id;
    }
}