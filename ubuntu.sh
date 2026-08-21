#!/data/data/com.termux/files/usr/bin/bash

time1="$( date +"%r" )"

log_prefix () {
printf "\x1b[38;5;214m[%s]\e[0m" "${time1}"
}

log_info () {
log_prefix
printf " \x1b[38;5;83m[Installer thread/INFO]:\e[0m \x1b[38;5;87m %s\n" "$1"
}

log_warning () {
log_prefix
printf " \x1b[38;5;227m[WARNING]:\e[0m \x1b[38;5;87m %s\n" "$1"
}

log_error () {
log_prefix
printf " \x1b[38;5;203m[ERROR]:\e[0m \x1b[38;5;87m %s\n" "$1"
printf "\e[0m"
}

log_question () {
log_prefix
printf " \x1b[38;5;127m[QUESTION]:\e[0m \x1b[38;5;87m %s" "$1"
}

require_command () {
if [ -z "$(command -v "$1")" ];then
log_error "Please install $1."
exit 1
fi
}

install1 () {
directory=ubuntu-fs
UBUNTU_VERSION=jammy
if [ -d "$directory" ];then
first=1
log_warning "Skipping the download and the extraction"
else
require_command proot
require_command wget
fi
if [ "$first" != 1 ];then
if [ -f "ubuntu.tar.gz" ];then
rm -rf ubuntu.tar.gz
fi
if [ ! -f "ubuntu.tar.gz" ];then
log_info "Downloading the ubuntu rootfs, please wait..."
ARCHITECTURE=$(dpkg --print-architecture)
case "$ARCHITECTURE" in
aarch64) ARCHITECTURE=arm64;;
arm) ARCHITECTURE=armhf;;
amd64|x86_64) ARCHITECTURE=amd64;;
*)
log_error "Unknown architecture :- $ARCHITECTURE"
exit 1
;;

esac

wget https://partner-images.canonical.com/core/${UBUNTU_VERSION}/current/ubuntu-${UBUNTU_VERSION}-core-cloudimg-${ARCHITECTURE}-root.tar.gz -q -O ubuntu.tar.gz 
log_info "Download complete!"

fi

cur=`pwd`
mkdir -p $directory
cd $directory
log_info "Decompressing the ubuntu rootfs, please wait..."
proot --link2symlink tar -zxf $cur/ubuntu.tar.gz --exclude='dev'||:
log_info "The ubuntu rootfs have been successfully decompressed!"
log_info "Fixing the resolv.conf, so that you have access to the internet"
printf "nameserver 8.8.8.8\nnameserver 8.8.4.4\n" > etc/resolv.conf
stubs=()
stubs+=('usr/bin/groups')
for f in ${stubs[@]};do
log_info "Writing stubs, please wait..."
echo -e "#!/bin/sh\nexit" > "$f"
done
log_info "Successfully wrote stubs!"
cd $cur

fi

mkdir -p ubuntu-binds
bin=startubuntu.sh
log_info "Creating the start script, please wait..."
cat > $bin <<- EOM
#!/bin/bash
cd \$(dirname \$0)
## unset LD_PRELOAD in case termux-exec is installed
unset LD_PRELOAD
command="proot"
## uncomment following line if you are having FATAL: kernel too old message.
#command+=" -k 4.14.81"
command+=" --link2symlink"
command+=" -0"
command+=" -r $directory"
if [ -n "\$(ls -A ubuntu-binds)" ]; then
    for f in ubuntu-binds/* ;do
      . \$f
    done
fi
command+=" -b /dev"
command+=" -b /proc"
command+=" -b /sys"
command+=" -b ubuntu-fs/tmp:/dev/shm"
command+=" -b /data/data/com.termux"
command+=" -b /:/host-rootfs"
command+=" -b /sdcard"
command+=" -b /storage"
command+=" -b /mnt"
command+=" -w /root"
command+=" /usr/bin/env -i"
command+=" HOME=/root"
command+=" PATH=/usr/local/sbin:/usr/local/bin:/bin:/usr/bin:/sbin:/usr/sbin:/usr/games:/usr/local/games"
command+=" TERM=\$TERM"
command+=" LANG=C.UTF-8"
command+=" /bin/bash --login"
com="\$@"
if [ -z "\$1" ];then
    exec \$command
else
    \$command -c "\$com"
fi
EOM
log_info "The start script has been successfully created!"
log_info "Fixing shebang of startubuntu.sh, please wait..."
termux-fix-shebang $bin
log_info "Successfully fixed shebang of startubuntu.sh! "
log_info "Making startubuntu.sh executable please wait..."
chmod +x $bin
log_info "Successfully made startubuntu.sh executable"
log_info "Cleaning up please wait..."
rm ubuntu.tar.gz -rf
log_info "Successfully cleaned up!"
log_info "The installation has been completed! You can now launch Ubuntu with ./startubuntu.sh"
printf "\e[0m"

}
if [ "$1" = "-y" ];then
install1
elif [ "$1" = "" ];then
log_question "Do you want to install ubuntu-in-termux? [Y/n] "

read cmd1
if [ "$cmd1" = "y" ] || [ "$cmd1" = "Y" ];then
install1
else
log_error "Installation aborted."
exit
fi
else
log_error "Installation aborted."
fi
