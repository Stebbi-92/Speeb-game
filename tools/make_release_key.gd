extends SceneTree
## Makes the key pair Brelm's releases are signed with. Run once, on your own computer:
##   Godot --headless --path . -s tools/make_release_key.gd
## It writes brelm-release-key.pem (the private half) and brelm-release-key.pub (the public half) to your
## user folder, and prints both.
##  - The private half goes into GitHub: the repository's Settings > Secrets and variables > Actions >
##    New repository secret, named BRELM_SIGN_KEY. Keep the file somewhere safe and never commit it.
##  - The public half goes into scripts/updater.gd as RELEASE_KEY. Every game from that release on takes
##    only updates signed with the private half.


func _init() -> void:
	var key := Crypto.new().generate_rsa(3072)
	var home := OS.get_environment("USERPROFILE") if OS.get_name() == "Windows" else OS.get_environment("HOME")
	var priv := home.path_join("brelm-release-key.pem")
	var pub := home.path_join("brelm-release-key.pub")
	if FileAccess.file_exists(priv):
		print("%s is already there. Move it away first if you mean to make a new key (games that know the old one would refuse the new)." % priv)
		quit(1)
		return
	key.save(priv)
	key.save(pub, true)
	print("Private half (the BRELM_SIGN_KEY secret), saved as %s:\n" % priv)
	print(key.save_to_string())
	print("Public half (RELEASE_KEY in scripts/updater.gd), saved as %s:\n" % pub)
	print(key.save_to_string(true))
	quit()
