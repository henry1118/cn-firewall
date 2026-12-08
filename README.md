# cn-firewall (`cn-fw`)

基于 `nftables` 的轻量级中国大陆 IPv4 访问控制工具，支持 Ubuntu、Debian、CentOS、RHEL、Rocky Linux、AlmaLinux、Fedora 等主流 Linux 发行版。

## 功能特性

- **一键开关大陆访问**：通过 `cn-fw block` / `cn-fw allow` 随时禁止或放行中国大陆 IPv4 访问，无需重新下载 IP 库，毫秒级生效。
- **大陆 IP 白名单**：支持添加和删除单个 IP 或 CIDR 网段（`cn-fw whitelist add/del`），白名单优先级高于拦截规则。
- **不破坏现有防火墙**：使用独立的 `table inet cn_firewall`（`priority -10`），不会清空系统已有的 `ufw`、`firewalld`、`docker` 等规则。
- **开机自启与持久化**：自动注册 `cn-firewall.service` systemd 服务，重启后自动保持拦截/放行状态及白名单。
- **自动更新 IP 库**：通过 `cn-fw update` 从 `ipdeny.com` 拉取最新大陆 IPv4 聚合网段，更新后自动保留当前开关状态和白名单。

## 快速安装

```bash
git clone https://github.com/henry1118/cn-firewall.git
cd cn-firewall
sudo bash install.sh
```

安装脚本会自动完成以下操作：
1. 检测包管理器（`apt-get` / `dnf` / `yum` / `apk`），自动安装缺失的 `nftables`、`python3`、`curl`。
2. 安装 `cn-fw` 与 `update-cn-firewall.sh` 到 `/usr/local/sbin/` 并软链至 `/usr/local/bin/cn-fw`。
3. 配置 `cn-firewall.service` 开机自启。
4. 拉取最新中国大陆 IPv4 列表并默认开启拦截模式（`block`）。

## 使用说明

### 1. 禁止 / 打开大陆访问

```bash
# 禁止大陆 IP 访问（白名单除外）
sudo cn-fw block

# 打开大陆 IP 访问
sudo cn-fw allow

# 查看当前状态、白名单和生效的 nftables 规则
sudo cn-fw status
```

> 别名：`block` 等效于 `deny` / `off`；`allow` 等效于 `open` / `on`。

### 2. 管理大陆 IP 白名单

```bash
# 添加单个 IP 或 CIDR 网段到白名单
sudo cn-fw whitelist add 1.2.3.4
sudo cn-fw whitelist add 223.5.5.0/24

# 删除白名单中的 IP 或网段
sudo cn-fw whitelist del 1.2.3.4
sudo cn-fw whitelist del 223.5.5.0/24

# 查看当前白名单
sudo cn-fw whitelist list
```

> 简写：`whitelist` 可简写为 `wl`，`del` 可用 `rm`。

### 3. 更新大陆 IP 库

```bash
sudo cn-fw update
```

## 配置文件说明

| 路径 | 说明 |
| :--- | :--- |
| `/etc/cn-firewall.mode` | 当前模式（`block` 或 `allow`） |
| `/etc/cn-firewall-whitelist.txt` | 白名单 IP / CIDR 列表（每行一条） |
| `/etc/cn-firewall-v4.txt` | 缓存的中国大陆 IPv4 网段 |
| `/etc/cn-firewall.nft` | 生成的 `nftables` 规则文件 |

## 卸载

```bash
sudo bash uninstall.sh
```
