# Inphic i9 OpenWrt

这是英菲克 i9 / Allwinner A83T（H8）盒子的 OpenWrt 固件发布页。  
镜像是干净的：不含节点、订阅链接、热点密码、root 密码或其他个人数据。

拿到镜像后，需要自己导入订阅，并设置登录密码。

## 硬件要求

- 设备：Inphic i9，主板丝印 A88D
- SoC：Allwinner A83T / H8
- 内存：1 GiB
- 存储：板载 eMMC，无 SD 卡槽
- 网口：1 个百兆口
- USB1：FEL 刷机口，也是 USB 串口
- USB2：USB 键盘
- HDMI：本地终端，1280x720
- 无线：2.4 GHz 热点

请只刷这一款主板。不要把香蕉派 M3 或其他 A83T 镜像写进来。

## 发布内容

| 路径 | 说明 |
| --- | --- |
| `firmware/inphic-i9-emmc.img` | 可写入 eMMC 的完整启动镜像 |
| `firmware/inphic-i9.itb` | OpenWrt FIT，已包含在 eMMC 镜像中 |
| `firmware/boot.scr` | eMMC 启动脚本 |
| `firmware/u-boot-emmc.bin` | eMMC 用 TOC0 / U-Boot |
| `firmware/u-boot-fel.bin` | FEL 内存启动用 U-Boot |
| `firmware/fel-ram-boot.scr` | FEL 内存启动脚本 |
| `firmware/smc-return.bin` | FEL 启动前退出安全监控 |
| `tools/sunxi-fel.exe` | Windows FEL 工具 |
| `tools/zadig-2.9.exe` | Windows USB 驱动工具 |
| `tools/fel-ram-boot.ps1` | 内存启动，不改 eMMC |
| `tools/flash-emmc.ps1` | 把干净镜像写入 eMMC |
| `SHA256SUMS` | 文件校验值 |

本仓库不提供节点，不提供订阅，也不提供原厂 Android 镜像。

## 刷机前准备

1. 准备一根能传数据的 USB 线，接到盒子 **USB1**。
2. 电脑安装 OpenSSH 客户端。Windows 10/11 一般已自带 `ssh` 和 `scp`。
3. 盒子底部有 reset 键。进入 FEL 的方法：按住 reset，插入 USB1，看到电脑识别后再松开。
4. 第一次使用 Zadig：
   - 让盒子进入 FEL
   - 运行 `tools\zadig-2.9.exe`
   - 选中 Allwinner FEL 设备
   - 驱动选 **WinUSB**
   - 安装驱动

建议先做内存启动，确认这台盒子能跑这份固件，再写入 eMMC。内存启动不会改 eMMC。

这份固件的根文件系统在内存里。网页如果提示“系统在恢复（initramfs）模式下运行”，这是正常现象。你后来设置的密码、热点密码、订阅和节点会保存到 eMMC 的 `persist/`，断电重启后仍然有效。

## 内存启动

1. 盒子进入 FEL。
2. 在仓库根目录执行：

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\fel-ram-boot.ps1
```

3. 接上网线、HDMI，或继续用 USB1 看串口。
4. 启动完成后，盒子会从家里路由获取局域网地址。地址以 HDMI / 串口横幅为准。没有 HDMI、也没插着 USB1 时，到家里路由器的 DHCP 客户端列表里查找。

内存启动时：

- 用户名：`root`
- 网页：`http://<盒子地址>/`
- SSH：`ssh root@<盒子地址>`

如果这台盒子以前已经刷过本固件，并且保存过密码或节点，内存启动会先恢复这些旧设置。这时 SSH / 网页要用原来的 root 密码。  
如果这台盒子还是干净的，或者 eMMC 上没有旧的 `persist/`，初始密码为空，SSH 询问密码时直接回车。

每次重新启动后，SSH 主机密钥都可能变化。如果出现 `REMOTE HOST IDENTIFICATION HAS CHANGED`，先执行：

```powershell
ssh-keygen -R <盒子地址>
```

然后再重新连接。

## 写入 eMMC

确认内存启动正常后，再写 eMMC。写入会覆盖盒子当前系统。

1. 让盒子处于 OpenWrt 已启动状态。可以是刚才的内存启动，也可以是已经刷过本固件的系统。
2. 查到盒子当前局域网地址。
3. 在仓库根目录执行，把地址换成实际值：

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\flash-emmc.ps1 -BoxIp 192.168.1.50
```

如果还没设置 root 密码，SSH 询问密码时直接回车。  
如果这台盒子以前设置过密码，输入原来的 root 密码。

脚本会停止旧配置回写，写入干净镜像，并删除 FAT 里的 `persist/`。

4. 看到 `WRITE_OK` 后，立刻断电，拔掉 USB1，再上电冷启动。不要让盒子继续开着，否则旧配置仍可能被重新保存回去。
5. 冷启动后，用串口、HDMI 或网页确认网口地址、热点和网页都能起来。干净镜像冷启动后，应回到下面的第一次使用状态。

日常开机不需要插着 USB1。

## 第一次使用

干净镜像冷启动后，状态应是：

- 用户名 `root`，初始密码为空
- 没有预置订阅，也没有预置节点
- 热点名称 `i9vps`，热点密码由首次启动自动生成

### 登录

- SSH / 网页用户名都是 `root`
- 初始密码为空
- 登录后立刻设置密码：

```sh
passwd
```

也可以在网页里打开 **系统 → 管理权 → 路由器密码**。  
SSH 和网页用的是同一套 root 密码。设置后断电重启仍然有效。

USB1 串口和 HDMI 本地终端不校验这个密码。

### 查看地址和热点密码

首次启动会自动生成热点密码，并显示在：

- USB1 串口横幅
- HDMI 终端横幅
- 网页 **服务 → 本机状态**

热点名称：`i9vps`  
热点网关：`192.168.43.1`

没有 HDMI、也没插着 USB1 时，到家里路由器的 DHCP 客户端列表里查找盒子地址，再打开网页查看热点密码。

### 导入订阅

镜像里没有预置节点。导入方式二选一：

1. 网页打开 PassWall2，添加订阅并更新节点。
2. SSH 登录后执行：

```sh
inphic-sub import
```

然后粘贴订阅链接，回车。更新已保存的订阅：

```sh
inphic-sub update
```

导入成功后，可在本机状态页或 PassWall2 里切换节点。  
还没有节点时，本机状态页的当前代理节点为 `none`，`35000` / `35001` 也不会起来。

### 上网方式

有线设备继续接原来的家里路由，在客户端填写：

- 地址：盒子当前局域网 IP
- 端口：`35000`（SOCKS / HTTP / UDP）或 `35001`（HTTP）
- 无认证

无线设备连接热点 `i9vps`，输入当前热点密码后即可上网，不用再填代理。

国内地址直连，其余流量走当前节点。代理要等系统时钟同步完成，并且已经选好节点后才会启动。

## 以后只更新系统镜像

如果盒子已经能从 eMMC 启动本固件，可以只替换 FAT 里的 FIT：

```sh
# 在电脑上把 firmware/inphic-i9.itb 传到盒子后，于盒子 shell 执行
mkdir -p /mnt/boot
mount -t vfat /dev/mmcblk0p1 /mnt/boot
cp /tmp/inphic-i9.itb /mnt/boot/inphic-i9.itb
sync
umount /mnt/boot
reboot
```

从电脑传 FIT 时，如果 `scp` 报错，改用：

```powershell
scp -O .\firmware\inphic-i9.itb root@<盒子地址>:/tmp/inphic-i9.itb
```

不要删除 FAT 里的 `boot.scr`。`persist/` 用来保存你自己后来设置的订阅、节点、热点密码和 root 密码，更新 FIT 时不要删它。

## 校验

在仓库根目录执行：

```powershell
Get-FileHash .\firmware\inphic-i9-emmc.img -Algorithm SHA256
Get-FileHash .\firmware\inphic-i9.itb -Algorithm SHA256
Get-Content .\SHA256SUMS
```

结果应与 `SHA256SUMS` 一致。

## 许可

本仓库中的 OpenWrt 固件按 GNU GPL v2 发布，见 `LICENSE`。  
`sunxi-fel` 来自 sunxi-tools。`zadig` 来自 Zadig 项目。
