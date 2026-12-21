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
            "content" => "§fWelcome to the network!\n§7Choose where you want to go.",
            "buttons" => [
                ["text" => "§aEnter Roleplay"],
                ["text" => "§bHelp and rules"]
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
            $player->sendMessage("§6Commands: §f/rp §7to join Roleplay, §f/menu §7to open this menu, §f/register §7and §f/login §7for your account.");
        }
    }
}
