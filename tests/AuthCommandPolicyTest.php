<?php
declare(strict_types=1);

use network\core\AuthCommandPolicy;

require __DIR__ . "/../plugins-src/NetworkSuite/src/network/core/AuthCommandPolicy.php";

$cases = [
    ["/login", true],
    ["/LOGIN", true],
    ["/register", true],
    ["  /register   ", true],
    ["/login password", true],
    ["/transfer roleplay", false],
    ["/help", false],
    ["/plugins", false],
    ["//login", false],
    ["/login2", false],
    ["login", false],
    ["", false],
];

foreach($cases as [$command, $expected]){
    $actual = AuthCommandPolicy::allowsUnauthenticatedCommand($command);
    if($actual !== $expected){
        throw new RuntimeException(sprintf(
            "Command policy mismatch for '%s': expected %s, got %s",
            $command,
            $expected ? "allow" : "deny",
            $actual ? "allow" : "deny"
        ));
    }
}

fwrite(STDOUT, "AuthCommandPolicy checks passed (" . count($cases) . " cases).\n");
