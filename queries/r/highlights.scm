;; extends

; nightfox.nvim: Package names in library(pkg), require("pkg"), ... (falls back to @module).
(call
  function: (identifier) @_fn
  arguments: (arguments
    argument: (argument
      value: (identifier) @module.package))
  (#any-of? @_fn "library" "require" "requireNamespace" "loadNamespace"))

(call
  function: (identifier) @_fn
  arguments: (arguments
    argument: (argument
      value: (string
        content: (string_content) @module.package)))
  (#any-of? @_fn "library" "require" "requireNamespace" "loadNamespace"))
