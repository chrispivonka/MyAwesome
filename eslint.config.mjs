import { defineConfig, globalIgnores } from "eslint/config";
import nextVitals from "eslint-config-next/core-web-vitals";
import nextTs from "eslint-config-next/typescript";

const eslintConfig = defineConfig([
  ...nextVitals,
  ...nextTs,
  // Override default ignores of eslint-config-next.
  globalIgnores([
    // Default ignores of eslint-config-next:
    ".next/**",
    "out/**",
    "build/**",
    "next-env.d.ts",
    // OpenNext's Lambda bundles (scripts/ci.sh and `sst deploy` build them).
    ".open-next/**",
    // SST's generated platform types + the required triple-slash
    // reference convention in sst.config.ts — not our code.
    ".sst/**",
    "sst.config.ts",
  ]),
]);

export default eslintConfig;
