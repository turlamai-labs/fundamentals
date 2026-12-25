# 第 17 章 数据存储、数据库与灾难恢复

> 数据的持久化、完整性、可迁移性和恢复能力必须分别设计与验证。

## 一、让数据跨越程序的生命周期

报名程序在处理请求时，可以将用户资料暂时保存在内存中。但服务器重启之后，协会仍需要知道谁已经报名。持久化（Persistence）解决的正是让必要数据在进程退出或重启后仍可保留的问题。

持久化并不意味着所有存储方式具有相同的生命周期和访问范围。浏览器 Local Storage、IndexedDB、本地文件、关系型数据库与对象存储各有特点。浏览器中的数据适合某些个人状态，却不会自动成为所有用户共享的可信记录，也可能因站点数据清理、配额策略及设备故障而丢失。

缓存原则上应当能够重新生成，但有些应用可能混用缓存与重要数据存储，所以清理前必须确认数据归属。

数据库管理系统（Database Management System，DBMS）除了保存数据，还提供组织、查询、更新及一致性管理等能力。当系统需要多用户访问共享记录、约束数据关系或协调更新时，这些能力就十分重要。

## 二、将业务关系表达成数据结构

如果每次报名都保存姓名与活动名称，那么用户改名或者两个活动同名时，历史记录可能无法可靠关联。因此需要稳定标识及明确的数据关系。

关系型数据库（Relational Database）使用表、行、列等结构表示数据。主键（Primary Key）唯一标识一条记录，外键（Foreign Key）约束记录之间的引用关系，唯一约束（Unique Constraint）阻止违反指定唯一性规则的数据进入数据库。

报名系统可以分别建立 users、events 和 registrations 三张表。registrations 通过 user_id 和 event_id 引用用户与活动，再为这两个非空字段建立组合唯一约束，以防止同一用户重复报名同一活动。这样业务规则不仅存在于页面和接口中，也得到数据层的约束。

结构化查询语言（Structured Query Language，SQL）可以用于查询及操作这些关系。例如：

```sql
SELECT event_id, COUNT(*) AS registrations
FROM registrations
GROUP BY event_id;
```

这条语句按活动统计报名记录数。如果没有相应的数据约束，记录数并不必然等于独立报名人数。查询结果是否具有正确业务含义，取决于数据模型及实际状态。

## 三、在并发条件下维护正确性

假设活动只剩一个名额，两个请求都读取到剩余名额为一，再分别创建报名记录。每条读写语句可能都执行成功，但系统最终接受了两个人。

事务（Transaction）将多个数据库操作组织为逻辑工作单元。ACID 描述常见的事务属性：原子性要求一组操作整体提交或回滚；一致性要求在正确业务逻辑与约束下维持合法状态；隔离性控制并发事务的相互影响；持久性则关注已提交结果的保存保证。

但仅仅使用事务，并不能自动阻止所有竞争。数据库的隔离级别和实现不同，业务可能需要唯一约束、适当的锁或带条件的原子更新等机制。例如报名时可以尝试在同一事务内执行带剩余名额条件的扣减，再根据实际更新结果决定是否插入报名记录。如果插入失败，应让相关扣减一同回滚。具体实现仍需根据数据库行为验证并发条件。还应区分两种独立约束：同一用户不能重复报名，以及活动总人数不能超过容量。组合唯一约束只能直接保护前者，不能自动保护后者。若采用条件更新方案，还应检查剩余数量字段的初始状态、更新影响行数及事务失败后的回滚结果。

数据库索引主要支持查询效率，约束则保护数据规则。事务也不能自动回滚已发送的外部邮件或支付请求，跨系统操作需要额外的一致性与失败处理设计。

## 四、恢复过去与维持当前是不同目标

如果管理员误删了全部报名记录，而复制机制把删除迅速传播到所有实例，系统可能拥有多个完全一致却同样错误的副本。

复制（Replication）将变化传递给其他数据库实例，可用于提高可用性或读取能力。同步（Synchronization）使多个位置的数据趋于一致。备份（Backup）则保存可用于恢复的独立数据副本。前两种机制不一定保留错误发生之前的历史，因此不能直接替代备份。

常见的 3-2-1 策略建议至少保存三份数据，使用两种不同存储介质，并保留一份异地副本。实际设计还应考虑凭据隔离、不可变或离线副本及加密，避免单一故障同时破坏所有恢复路径。

恢复点目标（Recovery Point Objective，RPO）描述可以容忍的数据丢失时间范围，恢复时间目标（Recovery Time Objective，RTO）描述可以容忍的恢复耗时。每天备份一次通常无法满足仅丢失五分钟数据的要求；即使备份文件存在，也不能证明十分钟内一定能够恢复业务。

![配图：数据保护与恢复流程](../assets/database-recovery.svg)

备份验收需要通过恢复演练检查数据完整性、业务查询及实际恢复耗时，而不仅是确认备份任务没有报错。

## 五、迁移需要保存数据的含义

一份报名 CSV 可能保存姓名与活动名称，却遗漏内部标识、关系约束、管理员权限或上传附件。如果导入另一套系统后记录行数相同，仍不能证明业务状态得到完整保留。

数据导出有助于提高可移植性，但 CSV、JSON、数据库逻辑备份、物理备份及增量日志承担不同职责。迁移（Migration）需要明确字段与类型映射、标识关系、约束及附件，检查目标系统能否正确处理历史记录和关键业务流程。

平台锁定（Vendor Lock-in）也不仅来自数据格式，还可能来自专用 API、权限体系与运行环境。因此在采用新平台时，需要考虑未来如何取得必要数据、重建行为以及验证迁移结果。

数据变化需要恢复路径，代码变化也需要能够定位和审查。下一章将把同样的工程思想应用于源代码、依赖和构建过程。

## 六、实践：执行恢复演练

使用独立测试目录和虚构数据，若已安装 Racket，可运行以下程序建立 SQLite 数据库、创建备份并检查恢复副本：

```racket
#lang racket/base
(require db racket/file racket/string)

(define directory (make-temporary-file "recovery-~a" 'directory))
(define backup-path (build-path directory "backup.db"))

(define source (sqlite3-connect #:database 'temporary))
(query-exec source "CREATE TABLE records (id INTEGER PRIMARY KEY)")
(query-exec source "INSERT INTO records VALUES (1)")

;; SQLite writes a consistent copy of the database into a new file.
(query-exec source (format "VACUUM INTO '~a'"
                           (string-replace (path->string backup-path) "\\" "/")))

;; The copy is opened read-only and checked like a restored backup.
(define backup (sqlite3-connect #:database backup-path #:mode 'read-only))
(unless (= 1 (query-value backup "SELECT COUNT(*) FROM records"))
  (raise-user-error 'recovery "The backup does not hold the record"))
(unless (equal? "ok" (query-value backup "PRAGMA integrity_check"))
  (raise-user-error 'recovery "The backup did not pass the integrity check"))
(displayln "backup verified")
```

这只是单数据库的最小练习，不包含附件、配置及生产权限恢复。示例用 SQLite 的 `VACUUM INTO` 生成一致的数据库副本，再以只读方式打开副本，核对记录数与完整性检查结果；任何一项不符都会报错。真实恢复演练应在隔离环境完成，验证业务查询、数据完整性及实际恢复耗时。

## 七、与 Agent 协作

请识别全部数据存储位置、数据模型和持久化机制，定义 RPO、RTO 及备份保留策略。在隔离环境执行恢复演练，检查约束、记录数、附件和关键业务流程；未经授权不清理生产数据、不覆盖原数据库。

## 八、知识检验

- 为什么复制不能代替备份？
- 主键、外键和唯一约束有何区别？
- RPO 与 RTO 分别衡量什么？
- 为什么能够导出 CSV 不代表能够完整迁移系统？

进阶方向：数据库规范化、事务隔离、WAL、时间点恢复（PITR）、数据库迁移与灾难恢复。
