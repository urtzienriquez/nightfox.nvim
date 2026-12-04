;; extends

; nightfox.nvim: Package names in `using` / `import` (falls back to @module).
(using_statement
  (identifier) @module.package)

(import_statement
  (identifier) @module.package)

(selected_import
  .
  (identifier) @module.package)
