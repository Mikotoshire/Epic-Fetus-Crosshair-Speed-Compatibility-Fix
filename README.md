# Epic Fetus Crosshair Speed Compatibility Fix

**史诗胎儿博士准星移速兼容性修复** · [Steam 创意工坊 / Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3859326432) · [English](#english)

《以撒的结合》忏悔+ 的非官方 Lua Mod，无需 REPENTOGON。演示 GIF 可在工坊页面查看。

## 功能

- **作孽双子**的准星与主准星同速移动，保留左右间距。靠墙时，间距会随可用空间缩小。普通莉莉丝使用淫魔的准星作为参照。
- **主动道具格罗**的准星会追向主准星，转向和停下时带有轻微惯性。
- **堕化莉莉丝**使用大准星。松开射击键后，导弹仍会落下。再次按射击方向键可以继续调整这一发的落点。角色自带的格罗会等这一轮最后一枚导弹爆炸结束后再收回。

持有准星（Marked）时，堕化莉莉丝沿用常驻主准星。其他角色的双子保留原版的 Marked 瞄准方式。

## 安装与反馈

通过 Steam 创意工坊订阅，或按以下步骤手动安装。**只启用一份**，以免两份同名 Mod 同时处理射击。仓库代码与工坊版本可能不同步。

1. 退出游戏。在 GitHub 的 Code 菜单选择 Download ZIP 并解压。
2. 把包含 `main.lua` 和 `metadata.xml` 的文件夹改名为 `ReticleOrbit`，放进游戏的 `mods` 目录。检查路径为 `mods/ReticleOrbit/main.lua`，避免多套一层文件夹。
3. 重启游戏，在 Mods 菜单启用本 Mod。建议先备份存档，用新的一局测试。

**测试范围与风险**　AI 参与了代码生成、修改和自动化测试。已在忏悔+ 单人模式中实测，未经全面人工审计。多人模式和部分道具组合未验证。被遗忘者和堕化被遗忘者的骨棒攻击未作修改。其他接管射击输入、史诗准星或跟班瞄准的 Mod 可能造成冲突。

遇到问题时，请在 [Issues](https://github.com/Mikotoshire/Epic-Fetus-Crosshair-Speed-Compatibility-Fix/issues) 说明游戏版本、角色、道具组合、输入方式、复现步骤和相关 Mod。分享截图或日志前，请先遮住个人信息。

## English

An unofficial Lua mod for *The Binding of Isaac: Repentance+*. No REPENTOGON required. See the Workshop page for gameplay GIFs.

- **Twisted Pair** keeps pace with your main crosshair. The two crosshairs stay spaced apart where the room allows. For regular Lilith, they follow Incubus's crosshair.
- **Gello (active item)** follows your crosshair with a little momentum as you turn or stop.
- **Tainted Lilith** gets a full-sized crosshair. Release fire without canceling the strike, then press again to steer the same shot. Her own Gello retracts after the last explosion in the volley.

With Marked, Tainted Lilith aims using the persistent crosshair. Other characters keep Twisted Pair's vanilla Marked behavior.

### Installation and support

Subscribe on Steam or install manually. **Enable only one copy.** The repository and Workshop versions may differ.

1. Close the game. Choose **Code → Download ZIP** on GitHub and extract the archive.
2. Rename the folder containing `main.lua` and `metadata.xml` to `ReticleOrbit`. Put it in the game's `mods` folder. Check that the path ends in `mods/ReticleOrbit/main.lua`.
3. Restart the game and enable the mod in the Mods menu. Back up your saves and try a fresh run first.

**Testing and risks** · AI helped generate, revise and test the code. The mod was tested in Repentance+ single-player and has not undergone a full human audit. Multiplayer and some item combinations remain untested. Both versions of The Forgotten retain their original bone club attacks. Other mods that control firing inputs, Epic Fetus crosshairs or familiar targeting may conflict.

When [reporting a bug](https://github.com/Mikotoshire/Epic-Fetus-Crosshair-Speed-Compatibility-Fix/issues), include your game version, character, items, input method, steps to reproduce and relevant mods. Remove personal details from screenshots and logs before sharing.

## 许可 · License

Copyright © 2026 Mikotoshire. [GPL-3.0-only](LICENSE).

原创 Mod 代码采用 GNU GPL 第 3 版，仅限该版本。分发修改版时，请按许可证保留声明、标注修改和日期，并向接收者提供相应源码。游戏本体、角色图像、商标、演示和第三方素材不在这份代码许可的授权范围内。

The original mod code is licensed under GNU GPL version 3 only. If you distribute a modified version, preserve notices, identify and date your changes, and provide corresponding source to recipients under the license. This license does not cover the game, character art, trademarks, gameplay demos or third-party material.
