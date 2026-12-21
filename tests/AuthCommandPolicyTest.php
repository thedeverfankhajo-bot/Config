<?php
declare(strict_types=1);

use network\core\AuthCommandPolicy;

require __DIR__ . "/../plugins-src/NetworkSuite/src/network/core/AuthCommandPolicy.php";

$cases = [
    ["login", true],
    ["LOGIN", true],
    ["register", true],
    // Command aliases are resolved to the same primary label before this policy is evaluated.
    ["register", true],
    ["help", false],
    ["plugins", false],
    ["transfer", false],
    ["version", false],
    ["login2", false],
    ["NetworkSuite:login", false],
    ["", false],
    [null, false]
];

foreach($cases as [$resolvedLabel, $expected]){
    $actual = AuthCommandPolicy::allowsUnauthenticatedCommand($resolvedLabel);
    if($actual !== $expected){
        throw new RuntimeException(sprintf(
            "Command policy mismatch for '%s': expected %s, got %s",
            var_export($resolvedLabel, true),
            $expected ? "allow" : "deny",
            $actual ? "allow" : "deny"
        ));
    }
}

fwrite(STDOUT, "AuthCommandPolicy checks passed (" . count($cases) . " cases).\n");
