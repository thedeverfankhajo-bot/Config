<?php
declare(strict_types=1);

namespace network\core;

final class AuthCommandPolicy{

    public static function allowsUnauthenticatedCommand(string $message) : bool{
        return preg_match('~^/(?:login|register)(?:\\s|$)~i', trim($message)) === 1;
    }
}
