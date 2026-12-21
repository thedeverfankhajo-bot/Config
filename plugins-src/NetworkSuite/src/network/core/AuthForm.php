<?php
declare(strict_types=1);

namespace network\core;

use pocketmine\form\Form;
use pocketmine\player\Player;

final class AuthForm implements Form{

    public function __construct(
        private NetworkSuite $plugin,
        private bool $register
    ){}

    public function jsonSerialize() : array{
        $content = [
            [
                "type" => "label",
                "text" => $this->register
                    ? "Create your network account with a strong password."
                    : "Enter your network account password."
            ],
            [
                "type" => "input",
                "text" => "Password",
                "placeholder" => "At least 8 characters",
                "default" => ""
            ]
        ];
        if($this->register){
            $content[] = [
                "type" => "input",
                "text" => "Confirm password",
                "placeholder" => "Enter the password again",
                "default" => ""
            ];
        }
        return [
            "type" => "custom_form",
            "title" => $this->register ? "§aNetwork Registration" : "§bNetwork Login",
            "content" => $content
        ];
    }

    public function handleResponse(Player $player, $data) : void{
        if(!is_array($data) || !isset($data[1]) || !is_string($data[1])){
            return;
        }
        $password = $data[1];
        $confirm = $this->register && isset($data[2]) && is_string($data[2]) ? $data[2] : "";
        $this->plugin->processAuthentication($player, $this->register, $password, $confirm);
    }
}
