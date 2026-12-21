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
                    ? "برای ساخت حساب شبکه، یک رمز قوی انتخاب کن."
                    : "رمز حساب شبکهٔ خود را وارد کن."
            ],
            [
                "type" => "input",
                "text" => "رمز عبور",
                "placeholder" => "حداقل 8 کاراکتر",
                "default" => ""
            ]
        ];
        if($this->register){
            $content[] = [
                "type" => "input",
                "text" => "تکرار رمز عبور",
                "placeholder" => "رمز را دوباره وارد کن",
                "default" => ""
            ];
        }
        return [
            "type" => "custom_form",
            "title" => $this->register ? "§aثبت‌نام شبکه" : "§bورود به شبکه",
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
