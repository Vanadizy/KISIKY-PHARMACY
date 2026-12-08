-- Additive batch inventory foundation. Safe to run more than once.
-- Existing quantities are copied into one unknown-expiry legacy batch per branch/product.
CREATE TABLE IF NOT EXISTS product_batches (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  branch_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  batch_number VARCHAR(100) NOT NULL,
  expiry_date DATE NULL,
  quantity_units BIGINT UNSIGNED NOT NULL DEFAULT 0,
  cost_price DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  source_type VARCHAR(40) NOT NULL DEFAULT 'legacy',
  source_id BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_product_batches_batch_number (batch_number),
  KEY idx_product_batches_branch_product_expiry (branch_id, product_id, expiry_date),
  KEY idx_product_batches_expiry_stock (expiry_date, quantity_units),
  CONSTRAINT fk_product_batches_branch FOREIGN KEY (branch_id) REFERENCES branches(id),
  CONSTRAINT fk_product_batches_product FOREIGN KEY (product_id) REFERENCES products(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Preserve the current total exactly. Dates are intentionally NULL until staff verify them.
INSERT INTO product_batches(branch_id, product_id, batch_number, expiry_date, quantity_units, cost_price, source_type)
SELECT bi.branch_id, bi.product_id,
       CONCAT('LEGACY-', bi.branch_id, '-', bi.product_id), NULL, bi.stock_units,
       COALESCE(bi.cost_price, p.cost_price, 0), 'legacy'
FROM branch_inventory bi
JOIN products p ON p.id = bi.product_id
WHERE NOT EXISTS (
  SELECT 1 FROM product_batches pb
  WHERE pb.branch_id = bi.branch_id AND pb.product_id = bi.product_id AND pb.source_type = 'legacy'
);

CREATE TABLE IF NOT EXISTS sale_batch_allocations (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sale_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  batch_id BIGINT UNSIGNED NOT NULL,
  quantity_units BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_sale_batch_allocations_sale_product (sale_id, product_id),
  KEY idx_sale_batch_allocations_batch (batch_id),
  CONSTRAINT fk_sale_batch_allocations_sale FOREIGN KEY (sale_id) REFERENCES sales(id),
  CONSTRAINT fk_sale_batch_allocations_product FOREIGN KEY (product_id) REFERENCES products(id),
  CONSTRAINT fk_sale_batch_allocations_batch FOREIGN KEY (batch_id) REFERENCES product_batches(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
