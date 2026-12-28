# ==================
# functions
# ==================
function kubelog(){
	if [ $# -ge 3 ]; then
		# $1:namespace, $2:podname, $3:linenum
		kubectl logs -n $1 $2 --tail $3 -f
		return
	fi
	## $1:podname, $2:linenum（可选）
	if [ $# -ge 2 ]; then
		kubectl logs $1 --tail $2 -f
	else
		kubectl logs $1 -f
	fi
}

function kubeps(){
    if [ $# -gt 0 ]; then
	# $1: namespace
    	kubectl get pods -n $1 # -o wide
	return
    fi
    kubectl get pods # -o wide
}

function kubelogin(){
    if [ $# -gt 1 ]; then
	kubectl exec -n $1 -it $2 /bin/bash
	return
    fi
    pod_name=$1
    kubectl exec -it $pod_name /bin/bash
}

function kubedel(){
    if [ $# -gt 1 ]; then
	    kubectl delete pods -n $1 $2 &
	    return
    fi
    pod_name=$1
    kubectl delete pods $pod_name &
}

function kubestop(){
    if [ $# -gt 1 ]; then
	    kubectl scale --replicas=0 deploy $1 -n $2
	    return
    fi
    pod_name=$1
    kubectl scale --replicas=0 deploy $pod_name
}

function p16(){
    print $(printf %x $1 | sed 's/%//g')
}

## 推送新配置到远端
function gps(){
    branch_name=$1
    git push --set-upstream origin $branch_name
}

function gt(){
    tag=$1
    comment=$2
    git tag -a ${tag} -m ${comment} && git push origin ${tag}
}

function gts(){
    tag=$1
    git show ${tag}
}

## revert git version to the special commit which would lost all commit after the ojbect commit
function grevert(){
    commitid=$1
    git reset --hard ${commitid}
    # git push -f
}



## k8s: proxy of kubectl get svc
function kubesvc(){
    if [ $# -gt 0  ]; then
	kubectl get svc -n $1
   	return
    fi
    # else
    kubectl get svc
}

## 统计 git 代码贡献
function gcs(){
	git log | ag Author | awk '{a[$2]+=1}END{for (name in a) {print name, a[name]}}' | sort -nr -k 2
}

## cht.sh
function cht() {
	/bin/sh ~/.cht.sh "$@"
}

## convert unixtime into datetimestr
function u2t(){
	date -r "$1" "+%Y-%m-%d %H:%M:%S"
}

## convert datetimestr into unixtime
function t2u(){
	date -j -f "%Y-%m-%d %H:%M:%S" "$1" "+%s"
}

function zk(){
	if ! command -v zkCli >/dev/null 2>&1; then
		echo "zkCli 未安装，请先安装 zookeeper 客户端" >&2
		return 1
	fi
	zkCli -server "$1"
}

function mtr(){
	# 动态查找 mtr 路径，避免版本号硬编码
	local mtr_path
	if command -v mtr &>/dev/null; then
		mtr_path=$(command -v mtr)
	elif [[ -x /usr/local/sbin/mtr ]]; then
		mtr_path=/usr/local/sbin/mtr
	elif [[ -x /opt/homebrew/sbin/mtr ]]; then
		mtr_path=/opt/homebrew/sbin/mtr
	else
		echo "mtr not found"
		return 1
	fi
	sudo "$mtr_path" $1
}

# 仅当 ip.sh 存在时定义该函数
if [[ -f "$HOME/shell/shell-demo/ip.sh" ]]; then
	function ip(){
		sh "$HOME/shell/shell-demo/ip.sh" $@
	}
fi

## the mobile hdd
function hd(){
	# 条件判断，避免移动硬盘未挂载时报错
	if [[ -d '/Volumes/My Passport' ]]; then
		cd '/Volumes/My Passport'
	else
		echo "Error: Mobile HDD not mounted at /Volumes/My Passport"
		return 1
	fi
}

function fix_gh_history() {
	sh ~/.fix_gh_contribution.sh
}

# Create a new directory
function md() {
	mkdir -p "$@"
}

# caculate the size of a file or total size of a directory
function fsize() {
	if du -b /dev/null > /dev/null 2>&1; then
		local arg=-sbh;
	else
		local arg=-sh;
	fi
	if [[ -n "$@" ]]; then
		du $arg -- "$@";
	else
		du $arg .[^.]* ./*;
	fi;
}

# `o` with no args opens the current directory, otherwise opens the given 
function o() {
	if [ $# -eq 0 ]; then
		open .
	else
		open "$@"
	fi
}

function flushdns() {
	sudo killall -HUP mDNSResponder
}

# SSH 到 Raspberry Pi - 将这些移到 ~/.zsh_private 以避免公开配置
# function pi-u32() {
# 	ssh maxm@192.168.199.117
# }
#
# function pi-u64() {
# 	ssh maxm@192.168.0.119
# }
