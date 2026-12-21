<?php
declare(strict_types=1);
if($argc !== 3){
    fwrite(STDERR, "Usage: php build-phar.php <plugin-source-dir> <output.phar>\n");
    exit(2);
}
$source = realpath($argv[1]);
$output = $argv[2];
if($source === false || !is_dir($source) || !is_file($source . DIRECTORY_SEPARATOR . "plugin.yml")){
    fwrite(STDERR, "Invalid plugin source directory or missing plugin.yml.\n");
    exit(2);
}
if(file_exists($output)){ unlink($output); }
try{
    $phar = new Phar($output);
    $phar->startBuffering();
    $phar->buildFromDirectory($source);
    $phar->setStub($phar->createDefaultStub("src/network/core/NetworkSuite.php"));
    $phar->setSignatureAlgorithm(Phar::SHA256);
    $phar->stopBuffering();
    fwrite(STDOUT, "Created " . $output . " (" . filesize($output) . " bytes).\n");
}catch(Throwable $e){
    fwrite(STDERR, "PHAR build failed: " . $e->getMessage() . "\n");
    exit(1);
}
