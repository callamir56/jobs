-- Fixed By DevKarimi Team

CREATE TABLE IF NOT EXISTS `jobcreator_bossmenus` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_crafting` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  `has_recipes` tinyint(4) DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_duty` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_jobs` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `job_data` longtext NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `job_name` (`job_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_wardrobes` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_crafting` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  `has_recipes` tinyint(4) DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_markers` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `label` varchar(100) NOT NULL,
  `marker_type` varchar(50) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_visual` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  `interaction_type` varchar(50) NOT NULL,
  `interaction_data` longtext DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_recipes` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `crafting_id` int(11) NOT NULL,
  `item` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `amount` int(11) NOT NULL DEFAULT 1,
  `time` int(11) NOT NULL DEFAULT 5,
  `ingredients` longtext NOT NULL,
  PRIMARY KEY (`id`),
  KEY `crafting_id` (`crafting_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_registers` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_sellers` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `ped_model` varchar(50) DEFAULT 'a_m_y_business_01',
  `heading` float NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_seller_items` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `seller_id` int(11) NOT NULL,
  `item` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `price` int(11) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `seller_id` (`seller_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_shops` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `ped_model` varchar(50) DEFAULT 'a_m_y_business_01',
  `heading` float NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_shop_items` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `shop_id` int(11) NOT NULL,
  `item` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `price` int(11) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `shop_id` (`shop_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_stashes` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_public_wardrobes` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_recipes` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `crafting_id` int(11) NOT NULL,
  `item` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `amount` int(11) NOT NULL DEFAULT 1,
  `time` int(11) NOT NULL DEFAULT 5,
  `ingredients` longtext NOT NULL,
  PRIMARY KEY (`id`),
  KEY `crafting_id` (`crafting_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_registers` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_sellers` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `ped_model` varchar(50) DEFAULT 'a_m_y_business_01',
  `heading` float NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_seller_items` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `seller_id` int(11) NOT NULL,
  `item` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `price` int(11) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `seller_id` (`seller_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_shops` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `ped_model` varchar(50) DEFAULT 'a_m_y_business_01',
  `heading` float NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_shop_items` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `shop_id` int(11) NOT NULL,
  `item` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `price` int(11) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `shop_id` (`shop_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_society` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `balance` int(11) DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `job_name` (`job_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_stashes` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `job_name` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `coords` varchar(100) NOT NULL,
  `marker_type` int(11) DEFAULT 2,
  `marker_size` float DEFAULT 0.3,
  `marker_color` varchar(50) DEFAULT '255,200,0,255',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `jobcreator_stash_items` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `stash_id` varchar(100) NOT NULL,
  `item` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `count` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `stash_item` (`stash_id`, `item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
