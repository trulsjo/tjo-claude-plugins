// Lints the pre-commit checks. regexp's recommended rules include no-super-linear-backtracking,
// which flags a pattern that can backtrack exponentially, as 7a20778's QUOTED_FENCE did.
import js from "@eslint/js";
import regexp from "eslint-plugin-regexp";
import globals from "globals";

export default [
  js.configs.recommended,
  regexp.configs["flat/recommended"],
  {
    files: [".githooks/**/*.js"],
    languageOptions: { sourceType: "commonjs", globals: globals.node },
  },
];
