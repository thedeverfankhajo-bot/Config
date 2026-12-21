<?php
declare(strict_types=1);

namespace network\core;

use pocketmine\form\Form;
use pocketmine\player\Player;

final class LobbyMenuForm implements Form{

    public function __construct(private NetworkSuite $plugin){}

    public function jsonSerialize() : array{
        return [
            "type" => "form",
            "title" => "§bBedrock Network",
            "content" => "§fبه شبکه خوش آمدی!\n§7از منوی زیر وارد بخش موردنظرت شو.",
            "buttons" => [
                ["text" => "§aورود به Roleplay"],
                ["text" => "§bراهنما و قوانین"]
            ]
        ];
    }

    public function handleResponse(Player $player, $data) : void{
        if(!is_int($data)){
            return;
        }
        if($data === 0){
            $this->plugin->openRoleplay($player);
        }elseif($data === 1){
            $player->sendMessage("§6دستورها: §f/rp §7برای رول‌پلی، §f/menu §7برای منو، §f/register §7و §f/login §7برای حساب.");
        }
    }
}
