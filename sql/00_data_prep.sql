

-- 00_data_prep.sql: one-time cleanup after importing the Olist CSVs
-- Steps done outside SQL:
--   * The reviews CSV was trimmed to review_id, order_id, review_score before import
--     (free-text comments with line breaks broke the import wizard)
--   * Date columns were set to datetime2 and nullable columns marked Allow Nulls in the wizard

USE olistLogistics;
GO

-- The translation CSV's header row was imported as data. Remove it.
DELETE FROM dbo.product_category_name_translation
WHERE product_category_name = 'product_category_name';
GO