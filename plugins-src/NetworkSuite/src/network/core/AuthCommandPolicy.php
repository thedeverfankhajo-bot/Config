<?php
declare(strict_types=1);

namespace network\core;

final class AuthCommandPolicy{

    /**
     * Receives Command::getLabel() after the PocketMine command map resolves aliases.
     */
    public static function allowsUnauthenticatedCommand(?string $resolvedCommandLabel) : bool{
        return $resolvedCommandLabel !== null &&
            in_array(strtolower($resolvedCommandLabel), ["login", "register"], true);
    }
}
