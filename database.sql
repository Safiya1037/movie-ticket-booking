CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE
);
CREATE TABLE movies (
    movie_id SERIAL PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    duration_min INT NOT NULL CHECK (duration_min > 0)
);
CREATE TABLE screens (
    screen_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL
);
CREATE TABLE seats (
    seat_id SERIAL PRIMARY KEY,
    screen_id INT NOT NULL REFERENCES screens,
    seat_number VARCHAR(5) NOT NULL,
    UNIQUE (screen_id, seat_number)
);
CREATE TABLE shows (
    show_id SERIAL PRIMARY KEY,
    movie_id INT NOT NULL REFERENCES movies,
    screen_id INT NOT NULL REFERENCES screens,
    start_time TIMESTAMP NOT NULL,
    price NUMERIC(8,2) NOT NULL CHECK (price >= 0),
    UNIQUE (screen_id, start_time)
);
CREATE TABLE bookings (
    booking_id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users,
    show_id INT NOT NULL REFERENCES shows,
    status VARCHAR(10) NOT NULL DEFAULT 'CONFIRMED'
        CHECK (status IN ('CONFIRMED', 'CANCELLED')),
    booked_at TIMESTAMP NOT NULL DEFAULT now()
);
CREATE TABLE show_seats (
    show_id INT NOT NULL REFERENCES shows,
    seat_id INT NOT NULL REFERENCES seats,
    booking_id INT REFERENCES bookings,
    PRIMARY KEY (show_id, seat_id)
);

INSERT INTO users (name, email) VALUES
('Asha', 'asha@example.com'),
('Ravi', 'ravi@example.com'),
('Meena', 'meena@example.com');
INSERT INTO movies (title, duration_min) VALUES
('The Last Signal', 130), ('Monsoon Diaries', 115), ('Code Red', 140);
INSERT INTO screens (name) VALUES ('Screen 1'), ('Screen 2');
INSERT INTO seats (screen_id, seat_number)
SELECT s.screen_id, r.row_name || n
FROM screens s
CROSS JOIN (VALUES ('A'), ('B')) AS r(row_name)
CROSS JOIN generate_series(1, 5) AS n;
INSERT INTO shows (movie_id, screen_id, start_time, price) VALUES
(1, 1, '2027-01-05 10:00', 180),
(2, 1, '2027-01-05 14:00', 150),
(3, 2, '2027-01-05 18:00', 220);
INSERT INTO show_seats (show_id, seat_id)
SELECT sh.show_id, se.seat_id
FROM shows sh
JOIN seats se ON se.screen_id = sh.screen_id;

CREATE OR REPLACE FUNCTION book_seat(
    p_user_id INT, p_show_id INT, p_seat_number VARCHAR)
RETURNS INT
LANGUAGE plpgsql AS $$
DECLARE
    v_seat_id INT;
    v_booking_id INT;
BEGIN
    SELECT ss.seat_id INTO v_seat_id
    FROM show_seats ss
    JOIN seats s ON s.seat_id = ss.seat_id
    WHERE ss.show_id = p_show_id
      AND s.seat_number = p_seat_number
      AND ss.booking_id IS NULL
    FOR UPDATE OF ss;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Seat % is not available', p_seat_number;
    END IF;

    INSERT INTO bookings (user_id, show_id)
    VALUES (p_user_id, p_show_id)
    RETURNING booking_id INTO v_booking_id;

    UPDATE show_seats SET booking_id = v_booking_id
    WHERE show_id = p_show_id AND seat_id = v_seat_id;

    RETURN v_booking_id;
END;
$$;

CREATE OR REPLACE FUNCTION cancel_booking(p_booking_id INT)
RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE bookings SET status = 'CANCELLED'
    WHERE booking_id = p_booking_id AND status = 'CONFIRMED';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No active booking with ID %', p_booking_id;
    END IF;

    UPDATE show_seats SET booking_id = NULL
    WHERE booking_id = p_booking_id;
END;
$$;

CREATE INDEX idx_bookings_user ON bookings(user_id);
CREATE INDEX idx_bookings_show ON bookings(show_id);
CREATE INDEX idx_show_seats_booking ON show_seats(booking_id);