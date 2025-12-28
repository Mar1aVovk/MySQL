-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Хост: 127.0.0.1
-- Время создания: Дек 29 2025 г., 00:12
-- Версия сервера: 10.4.32-MariaDB
-- Версия PHP: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- База данных: `video_games_store`
--

DELIMITER $$
--
-- Процедуры
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `get_developer_stats` (`p_developer_id` INT)   BEGIN
    SELECT
        d.developer_name,
        d.country,
        COUNT(g.game_id) as total_games,
        AVG(g.rating) as avg_rating
    FROM developers d
    LEFT JOIN games g ON d.developer_id = g.developer_id
    WHERE d.developer_id = p_developer_id
    GROUP BY d.developer_id;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `purchase_game` (IN `p_user_id` INT, IN `p_game_id` INT)   BEGIN
    DECLARE v_price DECIMAL(10, 2);
    DECLARE v_game_title VARCHAR(100);

    SELECT title, price INTO v_game_title, v_price FROM games WHERE game_id = p_game_id;
    
    INSERT INTO purchases (user_id, game_id, purchase_date, price_paid)
    VALUES (p_user_id, p_game_id, NOW(), v_price);

    SELECT CONCAT('Вы купили "', v_game_title, '" за $', v_price) as message;
END$$

--
-- Функции
--
CREATE DEFINER=`root`@`localhost` FUNCTION `get_total_spent` (`p_user_id` INT) RETURNS DECIMAL(10,2) DETERMINISTIC BEGIN
    DECLARE total DECIMAL(10, 2);
    SELECT COALESCE(SUM(price_paid), 0) INTO total FROM purchases WHERE user_id = p_user_id;
    RETURN total;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `developers`
--

CREATE TABLE `developers` (
  `developer_id` int(11) NOT NULL,
  `developer_name` varchar(100) NOT NULL,
  `country` varchar(50) DEFAULT NULL,
  `foundation_year` year(4) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `developers`
--

INSERT INTO `developers` (`developer_id`, `developer_name`, `country`, `foundation_year`) VALUES
(1, 'Blizzard', 'USA', '1991'),
(2, 'CD Projekt Red', 'Poland', '2002'),
(3, 'Ubisoft', 'France', '1986'),
(4, 'Valve', 'USA', '1996');

-- --------------------------------------------------------

--
-- Структура таблицы `games`
--

CREATE TABLE `games` (
  `game_id` int(11) NOT NULL,
  `title` varchar(100) NOT NULL,
  `developer_id` int(11) DEFAULT NULL,
  `release_date` date DEFAULT NULL,
  `price` decimal(10,2) NOT NULL,
  `rating` decimal(3,2) DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `games`
--

INSERT INTO `games` (`game_id`, `title`, `developer_id`, `release_date`, `price`, `rating`) VALUES
(1, 'World of Warcraft', 1, '2004-11-23', 39.99, 4.80),
(2, 'The Witcher 3', 2, '2015-05-19', 29.99, 4.90),
(3, 'Assassin\'s Creed Valhalla', 3, '2020-11-10', 59.99, 4.50),
(4, 'Half-Life 2', 4, '2004-11-16', 9.99, 4.70),
(5, 'Diablo III', 1, '2012-05-15', 19.99, 4.60);

-- --------------------------------------------------------

--
-- Структура таблицы `game_genres`
--

CREATE TABLE `game_genres` (
  `game_id` int(11) NOT NULL,
  `genre_id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `game_genres`
--

INSERT INTO `game_genres` (`game_id`, `genre_id`) VALUES
(1, 1),
(1, 4),
(2, 1),
(2, 2),
(2, 3),
(3, 2),
(3, 3),
(4, 2),
(4, 5),
(5, 1),
(5, 2);

-- --------------------------------------------------------

--
-- Структура таблицы `genres`
--

CREATE TABLE `genres` (
  `genre_id` int(11) NOT NULL,
  `genre_name` varchar(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `genres`
--

INSERT INTO `genres` (`genre_id`, `genre_name`) VALUES
(2, 'Action'),
(3, 'Adventure'),
(5, 'FPS'),
(4, 'MMO'),
(1, 'RPG');

-- --------------------------------------------------------

--
-- Структура таблицы `purchases`
--

CREATE TABLE `purchases` (
  `purchase_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `game_id` int(11) DEFAULT NULL,
  `purchase_date` datetime NOT NULL,
  `price_paid` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Триггеры `purchases`
--
DELIMITER $$
CREATE TRIGGER `check_balance_before_purchase` BEFORE INSERT ON `purchases` FOR EACH ROW BEGIN
    DECLARE user_balance DECIMAL(10, 2);
    DECLARE game_price DECIMAL(10, 2);

    SELECT balance INTO user_balance FROM users WHERE user_id = NEW.user_id;
    SELECT price INTO game_price FROM games WHERE game_id = NEW.game_id;

    IF user_balance < game_price THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недостаточно средств на балансе';
    END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `deduct_balance_after_purchase` AFTER INSERT ON `purchases` FOR EACH ROW BEGIN
    UPDATE users SET balance = balance - NEW.price_paid WHERE user_id = NEW.user_id;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `reviews`
--

CREATE TABLE `reviews` (
  `review_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `game_id` int(11) DEFAULT NULL,
  `rating` int(11) DEFAULT NULL CHECK (`rating` >= 1 and `rating` <= 5),
  `comment` text DEFAULT NULL,
  `review_date` date NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Триггеры `reviews`
--
DELIMITER $$
CREATE TRIGGER `update_game_rating_after_review` AFTER INSERT ON `reviews` FOR EACH ROW BEGIN
    UPDATE games g
    SET g.rating = (
        SELECT AVG(r.rating)
        FROM reviews r
        WHERE r.game_id = NEW.game_id
    )
    WHERE g.game_id = NEW.game_id;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `users`
--

CREATE TABLE `users` (
  `user_id` int(11) NOT NULL,
  `username` varchar(50) NOT NULL,
  `email` varchar(100) NOT NULL,
  `registration_date` date NOT NULL,
  `balance` decimal(10,2) DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Дамп данных таблицы `users`
--

INSERT INTO `users` (`user_id`, `username`, `email`, `registration_date`, `balance`) VALUES
(1, 'gamer1', 'gamer1@mail.com', '2023-01-15', 50.00),
(2, 'player2', 'player2@mail.com', '2023-02-20', 100.00),
(3, 'streamer3', 'streamer3@mail.com', '2023-03-10', 25.00),
(4, 'pro_gamer', 'pro@mail.com', '2023-04-05', 200.00);

--
-- Индексы сохранённых таблиц
--

--
-- Индексы таблицы `developers`
--
ALTER TABLE `developers`
  ADD PRIMARY KEY (`developer_id`);

--
-- Индексы таблицы `games`
--
ALTER TABLE `games`
  ADD PRIMARY KEY (`game_id`),
  ADD KEY `developer_id` (`developer_id`);

--
-- Индексы таблицы `game_genres`
--
ALTER TABLE `game_genres`
  ADD PRIMARY KEY (`game_id`,`genre_id`),
  ADD KEY `genre_id` (`genre_id`);

--
-- Индексы таблицы `genres`
--
ALTER TABLE `genres`
  ADD PRIMARY KEY (`genre_id`),
  ADD UNIQUE KEY `genre_name` (`genre_name`);

--
-- Индексы таблицы `purchases`
--
ALTER TABLE `purchases`
  ADD PRIMARY KEY (`purchase_id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `game_id` (`game_id`);

--
-- Индексы таблицы `reviews`
--
ALTER TABLE `reviews`
  ADD PRIMARY KEY (`review_id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `game_id` (`game_id`);

--
-- Индексы таблицы `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `username` (`username`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT для сохранённых таблиц
--

--
-- AUTO_INCREMENT для таблицы `developers`
--
ALTER TABLE `developers`
  MODIFY `developer_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT для таблицы `games`
--
ALTER TABLE `games`
  MODIFY `game_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT для таблицы `genres`
--
ALTER TABLE `genres`
  MODIFY `genre_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT для таблицы `purchases`
--
ALTER TABLE `purchases`
  MODIFY `purchase_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT для таблицы `reviews`
--
ALTER TABLE `reviews`
  MODIFY `review_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT для таблицы `users`
--
ALTER TABLE `users`
  MODIFY `user_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- Ограничения внешнего ключа сохраненных таблиц
--

--
-- Ограничения внешнего ключа таблицы `games`
--
ALTER TABLE `games`
  ADD CONSTRAINT `games_ibfk_1` FOREIGN KEY (`developer_id`) REFERENCES `developers` (`developer_id`);

--
-- Ограничения внешнего ключа таблицы `game_genres`
--
ALTER TABLE `game_genres`
  ADD CONSTRAINT `game_genres_ibfk_1` FOREIGN KEY (`game_id`) REFERENCES `games` (`game_id`),
  ADD CONSTRAINT `game_genres_ibfk_2` FOREIGN KEY (`genre_id`) REFERENCES `genres` (`genre_id`);

--
-- Ограничения внешнего ключа таблицы `purchases`
--
ALTER TABLE `purchases`
  ADD CONSTRAINT `purchases_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`),
  ADD CONSTRAINT `purchases_ibfk_2` FOREIGN KEY (`game_id`) REFERENCES `games` (`game_id`);

--
-- Ограничения внешнего ключа таблицы `reviews`
--
ALTER TABLE `reviews`
  ADD CONSTRAINT `reviews_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`),
  ADD CONSTRAINT `reviews_ibfk_2` FOREIGN KEY (`game_id`) REFERENCES `games` (`game_id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
