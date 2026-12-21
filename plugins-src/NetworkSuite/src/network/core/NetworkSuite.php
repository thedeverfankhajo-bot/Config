<?php
declare(strict_types=1);

namespace network\core;

use pocketmine\command\Command;
use pocketmine\command\CommandSender;
use pocketmine\event\Listener;
use pocketmine\event\block\BlockBreakEvent;
use pocketmine\event\block\BlockPlaceEvent;
use pocketmine\event\entity\EntityDamageByEntityEvent;
use pocketmine\event\player\PlayerChatEvent;
use pocketmine\event\player\PlayerDropItemEvent;
use pocketmine\event\player\PlayerInteractEvent;
use pocketmine\event\player\PlayerJoinEvent;
use pocketmine\event\player\PlayerMoveEvent;
use pocketmine\event\player\PlayerQuitEvent;
use pocketmine\form\Form;
use pocketmine\player\Player;
use pocketmine\plugin\PluginBase;
use pocketmine\scheduler\ClosureTask;

final class NetworkSuite extends PluginBase implements Listener{

    private string $mode = "lobby";
    /** @var array<string, true> */
    private array $authenticated = [];
    /** @var array<string, int> */
    private array $failedAttempts = [];
    /** @var array<string, int> */
    private array $lastReward = [];

    protected function onEnable() : void{
        @mkdir($this->getDataFolder());
        $this->saveDefaultConfig();
        $this->mode = strtolower((string) $this->getConfig()->get("mode", "lobby"));
        if(!in_array($this->mode, ["lobby", "roleplay"], true)){
            $this->getLogger()->warning("Invalid mode in config.yml; falling back to lobby.");
            $this->mode = "lobby";
        }
        $this->getServer()->getPluginManager()->registerEvents($this, $this);
        $this->getLogger()->info("NetworkSuite enabled in " . strtoupper($this->mode) . " mode.");
    }

    public function onJoin(PlayerJoinEvent $event) : void{
        $player = $event->getPlayer();
        if($this->mode === "lobby"){
            $this->getScheduler()->scheduleDelayedTask(new ClosureTask(function() use ($player) : void{
                if($player->isConnected()){
                    $this->beginAuthentication($player);
                }
            }), 20);
            $timeout = max(30, (int) $this->getConfig()->getNested("auth.timeout-seconds", 120));
            $this->getScheduler()->scheduleDelayedTask(new ClosureTask(function() use ($player) : void{
                if($player->isConnected() && !$this->isAuthenticated($player)){
                    $player->kick("Login timeout. Please reconnect and authenticate.");
                }
            }), $timeout * 20);
            return;
        }
        $this->ensureRoleplayAccount($player->getName());
        $player->sendMessage("§8[§aRP§8] §fبه بخش نقش‌آفرینی خوش آمدی. §7برای راهنما /rules و برای لابی /hub");
    }

    public function onQuit(PlayerQuitEvent $event) : void{
        $name = strtolower($event->getPlayer()->getName());
        unset($this->authenticated[$name], $this->failedAttempts[$name], $this->lastReward[$name]);
    }

    private function isAuthenticated(Player $player) : bool{
        return isset($this->authenticated[strtolower($player->getName())]);
    }

    private function beginAuthentication(Player $player) : void{
        $key = strtolower($player->getName());
        $xuid = (string) $player->getXuid();
        $sessionSeconds = max(0, (int) $this->getConfig()->getNested("auth.session-seconds", 43200));
        $account = $this->withJsonStore("accounts.json", function(array &$db) use ($key) : ?array{
            return isset($db[$key]) && is_array($db[$key]) ? $db[$key] : null;
        });
        if($account !== null && $xuid !== "" &&
            isset($account["xuid"], $account["last_login"]) &&
            hash_equals((string) $account["xuid"], $xuid) &&
            (time() - (int) $account["last_login"]) <= $sessionSeconds){
            $this->authenticated[$key] = true;
            $player->sendMessage("§aنشست امن شما تأیید شد؛ خوش آمدی.");
            $this->openLobbyMenu($player);
            return;
        }
        $player->sendMessage("§e" . (string) $this->getConfig()->getNested("lobby.welcome", "Welcome to the network."));
        $this->showAuthForm($player, $account === null);
    }

    private function showAuthForm(Player $player, bool $register) : void{
        $player->sendForm(new AuthForm($this, $register));
    }

    public function processAuthentication(Player $player, bool $register, string $password, string $confirm) : void{
        if(!$player->isConnected() || $this->isAuthenticated($player)){
            return;
        }
        $key = strtolower($player->getName());
        $minimum = max(8, (int) $this->getConfig()->getNested("auth.minimum-password-length", 8));
        if(strlen($password) < $minimum || strlen($password) > 72){
            $player->sendMessage("§cرمز باید حداقل " . $minimum . " و حداکثر 72 بایت باشد.");
            $this->showAuthForm($player, $register);
            return;
        }
        if($register && !hash_equals($password, $confirm)){
            $player->sendMessage("§cتکرار رمز با رمز اصلی یکسان نیست.");
            $this->showAuthForm($player, true);
            return;
        }

        $xuid = (string) $player->getXuid();
        if($xuid === ""){
            $player->sendMessage("§cشناسهٔ Xbox به backend نرسیده است. تنظیمات Waterdog و XUID forwarding را بررسی کنید.");
            return;
        }

        $result = $this->withJsonStore("accounts.json", function(array &$db) use ($key, $xuid, $password, $register) : string{
            if($register){
                if(isset($db[$key])){
                    return "exists";
                }
                $db[$key] = [
                    "password_hash" => password_hash($password, PASSWORD_DEFAULT),
                    "xuid" => $xuid,
                    "last_login" => time()
                ];
                return "registered";
            }
            if(!isset($db[$key]) || !is_array($db[$key])){
                return "not_registered";
            }
            $record = $db[$key];
            if(!isset($record["xuid"]) || !hash_equals((string) $record["xuid"], $xuid)){
                return "xuid_mismatch";
            }
            if(!isset($record["password_hash"]) || !password_verify($password, (string) $record["password_hash"])){
                return "bad_password";
            }
            $db[$key]["last_login"] = time();
            return "ok";
        });

        if($result === "registered" || $result === "ok"){
            $this->authenticated[$key] = true;
            unset($this->failedAttempts[$key]);
            $player->sendMessage($result === "registered" ? "§aحساب با موفقیت ساخته شد." : "§aورود موفق بود.");
            $this->openLobbyMenu($player);
            return;
        }

        $attempts = ($this->failedAttempts[$key] ?? 0) + 1;
        $this->failedAttempts[$key] = $attempts;
        $maxFailures = max(3, (int) $this->getConfig()->getNested("auth.max-failures", 5));
        $messages = [
            "exists" => "این حساب از قبل ثبت شده است؛ از /login استفاده کن.",
            "not_registered" => "حسابی با این نام ثبت نشده است؛ از /register استفاده کن.",
            "xuid_mismatch" => "این حساب به شناسهٔ Xbox دیگری متصل است.",
            "bad_password" => "رمز عبور اشتباه است."
        ];
        $player->sendMessage("§c" . ($messages[$result] ?? "احراز هویت ناموفق بود.") . " §7(" . $attempts . "/" . $maxFailures . ")");
        if($attempts >= $maxFailures){
            $player->kick("Too many authentication failures.");
            return;
        }
        $this->showAuthForm($player, $result === "not_registered" || ($register && $result !== "exists"));
    }

    private function openLobbyMenu(Player $player) : void{
        $player->sendForm(new LobbyMenuForm($this));
    }

    public function openRoleplay(Player $player) : void{
        if(!$this->isAuthenticated($player)){
            $player->sendMessage("§cابتدا باید وارد حساب شوی.");
            return;
        }
        $this->transfer($player, (string) $this->getConfig()->getNested("transfer.roleplay-server", "roleplay"));
    }

    public function openLobby(Player $player) : void{
        $this->transfer($player, (string) $this->getConfig()->getNested("transfer.lobby-server", "lobby"));
    }

    private function transfer(Player $player, string $server) : void{
        if($this->getServer()->getCommandMap()->getCommand("transfer") === null){
            $player->sendMessage("§cافزونهٔ WDPEPMTransfer نصب یا فعال نیست.");
            $this->getLogger()->error("Transfer requested but WDPEPMTransfer command is unavailable.");
            return;
        }
        $this->getServer()->dispatchCommand($player, "transfer " . preg_replace('/[^a-zA-Z0-9_-]/', '', $server));
    }

    public function onChat(PlayerChatEvent $event) : void{
        if($this->mode === "lobby" && !$this->isAuthenticated($event->getPlayer())){
            $event->setCancelled();
            $event->getPlayer()->sendMessage("§eابتدا از فرم ورود استفاده کن.");
            return;
        }
        if($this->mode === "roleplay"){
            $player = $event->getPlayer();
            $radius = max(5, (int) $this->getConfig()->getNested("roleplay.local-chat-radius", 60));
            $limit = $radius * $radius;
            $recipients = [];
            foreach($event->getRecipients() as $recipient){
                if($recipient instanceof Player &&
                    $recipient->getWorld() === $player->getWorld() &&
                    $player->getPosition()->distanceSquared($recipient->getPosition()) <= $limit){
                    $recipients[] = $recipient;
                }
            }
            $event->setRecipients($recipients);
        }
    }

    public function onMove(PlayerMoveEvent $event) : void{
        if($this->mode === "lobby" && !$this->isAuthenticated($event->getPlayer())){
            $event->setCancelled();
        }
    }

    public function onInteract(PlayerInteractEvent $event) : void{
        if($this->mode === "lobby" && !$this->isAuthenticated($event->getPlayer())){
            $event->setCancelled();
        }
    }

    public function onDrop(PlayerDropItemEvent $event) : void{
        if($this->mode === "lobby" && !$this->isAuthenticated($event->getPlayer())){
            $event->setCancelled();
        }
    }

    public function onDamage(EntityDamageByEntityEvent $event) : void{
        $damager = $event->getDamager();
        if($this->mode !== "lobby"){
            return;
        }
        if($damager instanceof Player && !$this->isAuthenticated($damager)){
            $event->setCancelled();
            return;
        }
        $target = $event->getEntity();
        if($target instanceof Player && !$this->isAuthenticated($target)){
            $event->setCancelled();
        }
    }

    public function onBlockBreak(BlockBreakEvent $event) : void{
        if($this->mode === "lobby" && !$this->isAuthenticated($event->getPlayer())){
            $event->setCancelled();
            return;
        }
        if($this->mode !== "roleplay"){
            return;
        }
        $player = $event->getPlayer();
        $record = $this->getRoleplayRecord($player->getName());
        if(($record["job"] ?? "citizen") === "miner"){
            $this->rewardActivity($player, (int) $this->getConfig()->getNested("roleplay.miner-block-reward", 2));
        }
    }

    public function onBlockPlace(BlockPlaceEvent $event) : void{
        if($this->mode === "lobby" && !$this->isAuthenticated($event->getPlayer())){
            $event->setCancelled();
            return;
        }
        if($this->mode !== "roleplay"){
            return;
        }
        $player = $event->getPlayer();
        $record = $this->getRoleplayRecord($player->getName());
        if(($record["job"] ?? "citizen") === "builder"){
            $this->rewardActivity($player, (int) $this->getConfig()->getNested("roleplay.builder-block-reward", 1));
        }
    }

    private function rewardActivity(Player $player, int $amount) : void{
        $key = strtolower($player->getName());
        $now = time();
        $cooldown = max(5, (int) $this->getConfig()->getNested("roleplay.reward-cooldown-seconds", 8));
        if(($this->lastReward[$key] ?? 0) + $cooldown > $now){
            return;
        }
        $this->lastReward[$key] = $now;
        if($amount > 0){
            $this->changeBalance($player->getName(), $amount);
            $player->sendMessage("§a+" . $this->money($amount) . " §7پاداش فعالیت");
        }
    }

    private function ensureRoleplayAccount(string $name) : array{
        $key = strtolower($name);
        return $this->withJsonStore("roleplay.json", function(array &$db) use ($key) : array{
            if(!isset($db[$key]) || !is_array($db[$key])){
                $db[$key] = [
                    "balance" => max(0, (int) $this->getConfig()->getNested("roleplay.starting-balance", 250)),
                    "job" => "citizen"
                ];
            }
            return $db[$key];
        });
    }

    private function getRoleplayRecord(string $name) : array{
        return $this->ensureRoleplayAccount($name);
    }

    private function changeBalance(string $name, int $delta) : int{
        $key = strtolower($name);
        return $this->withJsonStore("roleplay.json", function(array &$db) use ($key, $delta) : int{
            if(!isset($db[$key]) || !is_array($db[$key])){
                $db[$key] = [
                    "balance" => max(0, (int) $this->getConfig()->getNested("roleplay.starting-balance", 250)),
                    "job" => "citizen"
                ];
            }
            $db[$key]["balance"] = max(0, (int) ($db[$key]["balance"] ?? 0) + $delta);
            return (int) $db[$key]["balance"];
        });
    }

    private function money(int $amount) : string{
        $symbol = (string) $this->getConfig()->getNested("roleplay.currency-symbol", "$");
        return $symbol . number_format($amount);
    }

    /**
     * Executes a locked JSON read/modify/write operation.
     * @template T
     * @param callable(array<string, mixed>&):T $callback
     * @return T
     */
    private function withJsonStore(string $file, callable $callback) : mixed{
        $path = $this->getDataFolder() . $file;
        @mkdir(dirname($path), 0770, true);
        $handle = fopen($path, "c+");
        if($handle === false){
            throw new \RuntimeException("Unable to open data file: " . $path);
        }
        try{
            if(!flock($handle, LOCK_EX)){
                throw new \RuntimeException("Unable to lock data file: " . $path);
            }
            rewind($handle);
            $raw = stream_get_contents($handle);
            $decoded = json_decode($raw === false || $raw === "" ? "{}" : $raw, true);
            $data = is_array($decoded) ? $decoded : [];
            $result = $callback($data);
            $encoded = json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
            ftruncate($handle, 0);
            rewind($handle);
            if(fwrite($handle, $encoded) === false){
                throw new \RuntimeException("Unable to write data file: " . $path);
            }
            fflush($handle);
            flock($handle, LOCK_UN);
            return $result;
        }finally{
            fclose($handle);
        }
    }

    public function onCommand(CommandSender $sender, Command $command, string $label, array $args) : bool{
        $name = strtolower($command->getName());

        if($name === "setmoney"){
            if($this->mode !== "roleplay"){
                $sender->sendMessage("This command is only available on the roleplay server.");
                return true;
            }
            if(!$sender->hasPermission("networksuite.admin")){
                $sender->sendMessage("§cNo permission.");
                return true;
            }
            if(count($args) < 2 || !is_numeric($args[1]) || (int) $args[1] < 0){
                $sender->sendMessage("§eUsage: /setmoney <player> <amount>");
                return true;
            }
            $balance = $this->changeBalance((string) $args[0], (int) $args[1] - (int) ($this->getRoleplayRecord((string) $args[0])["balance"] ?? 0));
            $sender->sendMessage("§aBalance updated: " . $this->money($balance));
            return true;
        }

        if(!$sender instanceof Player){
            $sender->sendMessage("This command can only be used in-game.");
            return true;
        }
        $player = $sender;

        if($name === "register" || $name === "login"){
            if($this->mode !== "lobby"){
                $player->sendMessage("§cاین دستور فقط در لابی فعال است.");
                return true;
            }
            if($this->isAuthenticated($player)){
                $player->sendMessage("§aشما از قبل وارد شده‌اید.");
                return true;
            }
            $this->showAuthForm($player, $name === "register");
            return true;
        }

        if($name === "menu"){
            if($this->mode === "lobby" && $this->isAuthenticated($player)){
                $this->openLobbyMenu($player);
            }else{
                $player->sendMessage("§cپس از ورود به حساب می‌توانی منو را باز کنی.");
            }
            return true;
        }

        if($name === "rp"){
            if($this->mode !== "lobby"){
                $player->sendMessage("§cاز /hub برای بازگشت به لابی استفاده کن.");
                return true;
            }
            $this->openRoleplay($player);
            return true;
        }

        if($name === "hub"){
            if($this->mode === "roleplay"){
                $this->openLobby($player);
            }else{
                $player->sendMessage("§aشما هم‌اکنون در لابی هستید.");
            }
            return true;
        }

        if($this->mode !== "roleplay"){
            $player->sendMessage("§cاین دستور در بخش رول‌پلی فعال است.");
            return true;
        }

        if($name === "balance"){
            $record = $this->getRoleplayRecord($player->getName());
            $player->sendMessage("§aموجودی شما: §f" . $this->money((int) ($record["balance"] ?? 0)));
            return true;
        }

        if($name === "pay"){
            if(count($args) < 2 || !is_numeric($args[1])){
                $player->sendMessage("§eاستفاده: /pay <بازیکن> <مقدار>");
                return true;
            }
            $target = $this->getServer()->getPlayerExact((string) $args[0]);
            $amount = (int) $args[1];
            if($target === null || $target === $player || $amount < 1 || $amount > 1000000){
                $player->sendMessage("§cبازیکن آنلاین معتبر و مقدار بین 1 تا 1,000,000 لازم است.");
                return true;
            }
            $from = strtolower($player->getName());
            $to = strtolower($target->getName());
            $paid = $this->withJsonStore("roleplay.json", function(array &$db) use ($from, $to, $amount) : bool{
                $starting = max(0, (int) $this->getConfig()->getNested("roleplay.starting-balance", 250));
                foreach([$from, $to] as $key){
                    if(!isset($db[$key]) || !is_array($db[$key])){
                        $db[$key] = ["balance" => $starting, "job" => "citizen"];
                    }
                }
                if((int) ($db[$from]["balance"] ?? 0) < $amount){
                    return false;
                }
                $db[$from]["balance"] = (int) $db[$from]["balance"] - $amount;
                $db[$to]["balance"] = (int) $db[$to]["balance"] + $amount;
                return true;
            });
            if($paid){
                $player->sendMessage("§aپرداخت " . $this->money($amount) . " به " . $target->getName() . " انجام شد.");
                $target->sendMessage("§a" . $player->getName() . " مبلغ " . $this->money($amount) . " برایت فرستاد.");
            }else{
                $player->sendMessage("§cموجودی کافی نیست.");
            }
            return true;
        }

        if($name === "jobs"){
            $jobs = $this->getConfig()->getNested("roleplay.jobs", []);
            $player->sendMessage("§6شغل‌های موجود:");
            foreach($jobs as $job => $description){
                $player->sendMessage("§e" . $job . " §7- " . $description);
            }
            return true;
        }

        if($name === "job"){
            $record = $this->getRoleplayRecord($player->getName());
            if(!isset($args[0])){
                $player->sendMessage("§aشغل فعلی: §f" . (string) ($record["job"] ?? "citizen") . " §7| برای انتخاب /job <name>");
                return true;
            }
            $jobs = $this->getConfig()->getNested("roleplay.jobs", []);
            $job = strtolower((string) $args[0]);
            if(!is_array($jobs) || !array_key_exists($job, $jobs)){
                $player->sendMessage("§cشغل نامعتبر است؛ /jobs را ببین.");
                return true;
            }
            $key = strtolower($player->getName());
            $this->withJsonStore("roleplay.json", function(array &$db) use ($key, $job) : void{
                if(!isset($db[$key]) || !is_array($db[$key])){
                    $db[$key] = ["balance" => 250, "job" => "citizen"];
                }
                $db[$key]["job"] = $job;
            });
            $player->sendMessage("§aشغل جدید شما: §f" . $job);
            return true;
        }

        if($name === "rpme" || $name === "do"){
            $message = trim(implode(" ", $args));
            if($message === ""){
                $player->sendMessage("§eUsage: /" . $name . " <text>");
                return true;
            }
            $verb = $name === "rpme" ? "§d* " . $player->getName() . " " : "§7[DO] ";
            $this->broadcastLocal($player, $verb . $message);
            return true;
        }

        if($name === "roll"){
            $maximum = isset($args[0]) && is_numeric($args[0]) ? max(2, min(1000, (int) $args[0])) : 100;
            $value = random_int(1, $maximum);
            $this->broadcastLocal($player, "§e" . $player->getName() . " تاس انداخت: §a" . $value . "§7 از " . $maximum);
            return true;
        }

        if($name === "rules"){
            $player->sendMessage("§6قوانین رول‌پلی");
            $player->sendMessage("§f1. احترام به بازیکنان و حفظ نقش.");
            $player->sendMessage("§f2. متاگیم و پاورگیم ممنوع است.");
            $player->sendMessage("§f3. کلاهبرداری، توهین و اسپم ممنوع است.");
            $player->sendMessage("§f4. از /rpme و /do برای کنش و توصیف صحنه استفاده کن.");
            return true;
        }
        return false;
    }

    private function broadcastLocal(Player $origin, string $message) : void{
        $radius = max(5, (int) $this->getConfig()->getNested("roleplay.local-chat-radius", 60));
        $limit = $radius * $radius;
        foreach($this->getServer()->getOnlinePlayers() as $recipient){
            if($recipient->getWorld() === $origin->getWorld() &&
                $origin->getPosition()->distanceSquared($recipient->getPosition()) <= $limit){
                $recipient->sendMessage($message);
            }
        }
    }
}
