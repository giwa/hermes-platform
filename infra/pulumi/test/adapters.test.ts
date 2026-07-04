import { describe, expect, it } from "vitest";
import {
  assertSupportedAdapterMode,
  SUPPORTED_ADAPTER_MODES,
} from "../src/adapters/types";

describe("Pulumi VPS adapter modes", () => {
  it("allows only providerApi and sshBootstrap", () => {
    expect(SUPPORTED_ADAPTER_MODES).toEqual(["providerApi", "sshBootstrap"]);
    expect(assertSupportedAdapterMode("providerApi")).toBe("providerApi");
    expect(assertSupportedAdapterMode("sshBootstrap")).toBe("sshBootstrap");
  });

  it("rejects unsupported target management modes", () => {
    expect(() => assertSupportedAdapterMode("manualInventory")).toThrow(
      "Unsupported Pulumi adapter mode",
    );
    expect(() => assertSupportedAdapterMode("dynamicProvider")).toThrow(
      "Unsupported Pulumi adapter mode",
    );
  });
});
