# 安装与预览

这次是服务器插件，不能粘贴到“安装主题组件”里。当前交付仅包括 GitHub 代码，不会修改已上线主题。

## 1. 先在独立测试实例安装插件

由能管理 Discourse 服务器的人操作。标准 Docker 安装在测试服务器的 `containers/app.yml` 中现有 `after_code` 插件列表下添加：

```yaml
- git clone https://github.com/fnalways/discourse-olares-featured.git
```

按照现有列表的缩进放置，然后在测试服务器 `/var/discourse` 执行：

```sh
./launcher rebuild app
```

这是服务器重建操作，不要在生产论坛执行本步骤。非标准安装或托管服务请交由维护者按其部署方式添加插件。参考 [Discourse 官方插件安装说明](https://meta.discourse.org/t/install-plugins-on-a-self-hosted-site/19157)。

## 2. 管理员只做一次授权

在测试实例的 Admin 设置中搜索 `olares featured`：

- 打开 `olares_featured_enabled`。
- `olares_featured_editor_groups` 选择运营组，例如自己建立的 `featured-editors`。不需要给成员 admin 或 moderator。
- 保持 `olares_featured_public_feed_enabled` 关闭。

运营人员登录后打开论坛基础路径下的 `/olares-featured/manage`。例如 `/forum/olares-featured/manage`。可以将此入口加入浏览器书签；匹配的主题预览版也会向有权限的用户显示管理入口。

## 3. 添加卡片并在管理页预览

点击 Add card，填写英文或中文标题、站外 URL、封面。Related discussion 可以留空。保存后不会生成任何论坛帖子。封面上传成功就会显示 16:9 预览。

勾选 Publish 后的卡片可供运营预览；由于公共数据开关仍关闭，匿名访客无法读取这些卡片。

## 4. 预览与原首页一致的展示

在测试实例安装主题仓库的独立分支：

- Repository: `https://github.com/fnalways/olares-discourse-theme`
- Branch: `codex/featured-manager`

安装后关联测试实例中的主题，或使用主题预览功能。该组件新增 `featured_source`：

| 值 | 行为 |
| --- | --- |
| `settings` | 继续读取原来的 Featured 设置，默认值，不迁移或覆盖旧内容 |
| `plugin_preview` | 只有获授权的运营人员可读取已发布卡片，不向普通访客提供预览数据 |
| `plugin` | 读取公共卡片，必须另行开启插件的 public feed |

本次用 `plugin_preview`。原轮播、16:9 头图、可选讨论入口保持不变。**不要把分支合并到主题 main，不要更新生产组件或切换生产设置。**

已有线上主题不会因为 GitHub 新建插件仓库而改变；本次也不需要恢复之前的“测试主题”。独立测试实例用于验证服务器插件，与生产主题是两回事。

## 以后正式启用时

等测试通过并决定上线后，维护者才在生产实例安装插件；管理员授权运营组，运营添加内容，随后有计划地更新主题 adapter、选择 `plugin` 并打开 public feed。不是本次交付自动执行的步骤。

需要回退展示时，把主题 `featured_source` 切回 `settings`；旧设置完整保留。关闭 public feed 会停止对外返回卡片；关闭插件会停止全部插件功能。卸载代码不主动删除卡片数据表，备份和清理由维护者处理。
