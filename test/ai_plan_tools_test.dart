import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/core/database/database.dart';
import 'package:fittrack/features/ai/data/ai_tool_executor.dart';
import 'package:fittrack/features/ai/data/ai_tool_repos.dart';
import 'package:fittrack/features/ai/domain/ai_plan_args.dart';
import 'package:fittrack/features/ai/domain/ai_tool.dart';
import 'package:fittrack/features/ai/domain/ai_tool_router.dart';
import 'package:fittrack/features/plan/data/plan_repository_impl.dart';

import 'fake_database.dart';

/// 训练计划工具：参数校验 + 路由 + 端到端写库
void main() {
  group('参数解析（纯函数）', () {
    test('create：两天排期解析成 2 个 day，动作回落到 sets=3 / reps=10', () {
      final cmd = AiPlanArgs.createCommand({
        'name': '一周三练',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '杠铃卧推', 'sets': 4, 'reps': 8},
              {'exercise_name': '绳索下压'},
            ],
          },
          {
            'day_of_week': 3,
            'items': [
              {'exercise_name': '引体向上'},
            ],
          },
        ],
      });

      expect(cmd.name, '一周三练');
      expect(cmd.days.length, 2);
      expect(cmd.itemCount, 3);
      expect(cmd.days.first.items.first.base.sets, 4);
      // 没给 sets / reps → 默认 3 组 × 10 次（与模板同一口径）
      expect(cmd.days.first.items[1].base.sets, 3);
      expect(cmd.days.first.items[1].base.reps, 10);
    });

    test('mode=timed 能识别（中文"跟练"也认），缺省是组次', () {
      Map<String, dynamic> args(String? mode) => {
            'name': '居家',
            'days': [
              {
                'day_of_week': 1,
                'items': [
                  {'exercise_name': '深蹲', 'seconds': 40},
                ],
              },
            ],
            if (mode != null) 'mode': mode,
          };

      expect(AiPlanArgs.createCommand(args('timed')).isTimed, isTrue);
      expect(AiPlanArgs.createCommand(args('跟练')).isTimed, isTrue);
      expect(AiPlanArgs.createCommand(args('sets')).isTimed, isFalse);
      expect(AiPlanArgs.createCommand(args(null)).isTimed, isFalse,
          reason: '老调用不传 mode，必须还是组次计划');
    });

    test('day_of_week=7 归一成周日（0），不是直接报错', () {
      final cmd = AiPlanArgs.createCommand({
        'name': '周末练',
        'days': [
          {
            'day_of_week': 7,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      });
      expect(cmd.days.single.dayOfWeek, 0);
    });

    test('同一天排两次 → 抛错（模型容易把"周一两段"写成两条）', () {
      expect(
        () => AiPlanArgs.createCommand({
          'name': 'x',
          'days': [
            {
              'day_of_week': 1,
              'items': [
                {'exercise_name': 'a'},
              ],
            },
            {
              'day_of_week': 1,
              'items': [
                {'exercise_name': 'b'},
              ],
            },
          ],
        }),
        throwsA(isA<AiToolException>()),
      );
    });

    test('create 不给 days → 抛错', () {
      expect(
        () => AiPlanArgs.createCommand({'name': '空计划'}),
        throwsA(isA<AiToolException>()),
      );
    });

    test('update：既没新名字也没排期改动 → 抛错（别写空改动）', () {
      expect(
        () => AiPlanArgs.updateCommand({'id': 1}),
        throwsA(isA<AiToolException>()),
      );
    });

    test('update：同一层既替换又清空 → 抛错（语义冲突）', () {
      expect(
        () => AiPlanArgs.updateCommand({
          'id': 1,
          'days': [
            {
              'day_of_week': 1,
              'items': [
                {'exercise_name': 'a'},
              ],
            },
          ],
          'clear_days': [1],
        }),
        throwsA(isA<AiToolException>()),
      );
    });

    test('只改名字也是合法的 update', () {
      final cmd = AiPlanArgs.updateCommand({'id': 1, 'name': '减脂期'});
      expect(cmd.name, '减脂期');
      expect(cmd.days, isEmpty);
      expect(cmd.clearDays, isEmpty);
    });
  });

  group('路由', () {
    test('plan + action 翻译成对应的旧工具名', () {
      AiToolCall call(String action, [Map<String, dynamic> extra = const {}]) =>
          AiToolCall(
            id: 'x',
            name: AiMergedTools.plan,
            argumentsJson: jsonEncode({'action': action, ...extra}),
          );

      expect(normalize(call('create')).name, AiToolSpecs.createPlan);
      expect(normalize(call('update')).name, AiToolSpecs.updatePlan);
      expect(normalize(call('delete')).name, AiToolSpecs.deletePlan);
      expect(normalize(call('activate')).name, AiToolSpecs.activatePlan);
      // action 被剥掉，其余参数保留
      expect(normalize(call('delete', {'id': 3})).arguments['id'], 3);
    });

    test('只有 plan 的 delete 算危险操作', () {
      expect(isMergedDestructive(AiMergedTools.plan, 'delete'), isTrue);
      expect(isMergedDestructive(AiMergedTools.plan, 'create'), isFalse);
      expect(isMergedDestructive(AiMergedTools.plan, 'query'), isFalse);
      expect(AiToolSpecs.isDestructive(AiToolSpecs.deletePlan), isTrue);
      expect(AiToolSpecs.isReadOnly(AiToolSpecs.queryPlans), isTrue);
    });
  });

  group('端到端（内存库）', () {
    late AppDatabase db;
    late AiToolRepos repos;
    late AiToolExecutor executor;
    late int benchId;
    late int squatId;

    setUp(() async {
      db = fakeDatabase();
      repos = fakeToolRepos(db);
      executor = AiToolExecutor(repos: repos);

      // 内存库里带内置动作库种子，直接按名称取真实 id ——
      // 自己再插一份同名动作会让"按名字找 id"的结果不可预期
      final all = await db.select(db.exercises).get();
      int idOf(String name) =>
          all.firstWhere((e) => e.name == name, orElse: () => throw StateError('种子库里没有「$name」')).id;
      benchId = idOf('杠铃卧推');
      squatId = idOf('深蹲');
    });

    tearDown(() => db.close());

    Future<String> exec(String action, Map<String, dynamic> args) =>
        executor.execute(AiToolCall(
          id: 'call',
          name: AiMergedTools.plan,
          argumentsJson: jsonEncode({'action': action, ...args}),
        ));

    test('create 建出计划 + 排期，并自动设为当前计划', () async {
      final out = jsonDecode(await exec('create', {
        'name': '一周三练',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '杠铃卧推', 'sets': 4, 'reps': 8},
              {'exercise_name': '深蹲', 'sets': 3, 'reps': 12},
            ],
          },
          {
            'day_of_week': 3,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      }));

      expect(out['ok'], isTrue);
      final plans = await PlanRepositoryImpl(db).getAll();
      expect(plans.length, 1);
      expect(plans.single.name, '一周三练');
      expect(plans.single.isActive, isTrue);
      expect(plans.single.days.length, 3);
      // 动作名映射成了库里的真实 id
      expect(
        plans.single.days.where((d) => d.dayOfWeek == 1).map((d) => d.exerciseId),
        containsAll([benchId, squatId]),
      );
    });

    test('mode=timed 建出来的计划：每个动作 1 组、有时长、休息 0（连播）', () async {
      await exec('create', {
        'name': '居家跟练 15 分钟',
        'mode': 'timed',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '深蹲', 'seconds': 45},
              {'exercise_name': '卷腹', 'seconds': 30},
            ],
          },
        ],
      });

      final plan = (await PlanRepositoryImpl(db).getAll()).single;
      expect(plan.mode, 'timed');
      expect(plan.isTimed, isTrue);
      expect(plan.days, hasLength(2));
      for (final d in plan.days) {
        expect(d.targetSets, 1, reason: '跟练一个动作只做一遍');
        expect(d.targetReps, isNull, reason: '跟练不记次数');
        expect(d.targetDurationSec, greaterThan(0));
        expect(d.restSec, 0, reason: '休息 0 = 练完自动进下一个');
      }
    });

    test('跟练 + rounds=3：计划里记下 3 轮（一天把这段动作走 3 遍）', () async {
      await exec('create', {
        'name': '四动作循环三组',
        'mode': 'timed',
        'rounds': 3,
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '深蹲', 'seconds': 40},
              {'exercise_name': '卷腹', 'seconds': 30},
            ],
          },
        ],
      });

      final plan = (await PlanRepositoryImpl(db).getAll()).single;
      expect(plan.mode, 'timed');
      expect(plan.rounds, 3);
      // 单轮 2 个动作，一天 3 轮 —— 动作行本身还是各一条（轮数由训练页循环）
      expect(plan.days, hasLength(2));
    });

    test('缺动作且没开 create_missing_exercises → 报错，不写库', () async {
      await expectLater(
        exec('create', {
          'name': 'x',
          'days': [
            {
              'day_of_week': 1,
              'items': [
                {'exercise_name': '不存在的动作'},
              ],
            },
          ],
        }),
        throwsA(isA<AiToolException>()),
      );
      expect(await PlanRepositoryImpl(db).getAll(), isEmpty);
    });

    test('create_missing_exercises 补建的动作带上给的分类（不是一律力量）', () async {
      await exec('create', {
        'name': '拉伸日',
        'create_missing_exercises': true,
        'days': [
          {
            'day_of_week': 2,
            'items': [
              {
                'exercise_name': '猫式伸展',
                'category': 'stretch',
                'muscle_group': '背部',
              },
            ],
          },
        ],
      });

      final row = (await db.select(db.exercises).get())
          .firstWhere((e) => e.name == '猫式伸展');
      expect(row.category, 'stretch');
      expect(row.muscleGroup, '背部');
    });

    test('update 只改一天：其余天的排期必须保留（saveDays 是全量替换）', () async {
      await exec('create', {
        'name': '一周三练',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '杠铃卧推'},
            ],
          },
          {
            'day_of_week': 3,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
          {
            'day_of_week': 5,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      });
      final plan = (await PlanRepositoryImpl(db).getAll()).single;

      // 只把周三换成卧推
      await exec('update', {
        'id': plan.id,
        'days': [
          {
            'day_of_week': 3,
            'items': [
              {'exercise_name': '杠铃卧推'},
            ],
          },
        ],
      });

      final after = await PlanRepositoryImpl(db).getById(plan.id);
      final byDay = {for (final d in after!.days) d.dayOfWeek: d.exerciseId};
      expect(byDay.keys, containsAll([1, 3, 5]), reason: '周一和周五不能被顺手删掉');
      expect(byDay[3], benchId, reason: '周三应该被换成卧推');
      expect(byDay[1], benchId);
      expect(byDay[5], squatId);
    });

    test('update 用 clear_days 把某天改成休息', () async {
      await exec('create', {
        'name': '一周两练',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '杠铃卧推'},
            ],
          },
          {
            'day_of_week': 3,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      });
      final plan = (await PlanRepositoryImpl(db).getAll()).single;

      await exec('update', {'id': plan.id, 'clear_days': [3]});

      final after = await PlanRepositoryImpl(db).getById(plan.id);
      expect(after!.days.map((d) => d.dayOfWeek), [1]);
    });

    test('activate 保证同时只有一个当前计划', () async {
      final a = jsonDecode(await exec('create', {
        'name': 'A',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      }));
      final planA = a['plan_id'] as int;
      await exec('create', {
        'name': 'B',
        'days': [
          {
            'day_of_week': 2,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      });

      // 新建 B 时已经把 A 关掉了
      var plans = await PlanRepositoryImpl(db).getAll();
      expect(plans.where((p) => p.isActive).length, 1);

      await exec('activate', {'id': planA});
      plans = await PlanRepositoryImpl(db).getAll();
      final active = plans.where((p) => p.isActive).toList();
      expect(active.length, 1);
      expect(active.single.id, planA);
    });

    test('delete 删掉计划，且排期被级联清掉', () async {
      final created = jsonDecode(await exec('create', {
        'name': '临时计划',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      }));
      final id = created['plan_id'] as int;

      await exec('delete', {'id': id});

      expect(await PlanRepositoryImpl(db).getAll(), isEmpty);
      final rows = await db.select(db.planDays).get();
      expect(rows, isEmpty, reason: '外键 cascade 应该把 plan_days 一起删掉');
    });

    test('query 返回今天该练的动作', () async {
      final today = DateTime.now().weekday % 7;
      await exec('create', {
        'name': '今天练',
        'days': [
          {
            'day_of_week': today,
            'items': [
              {'exercise_name': '杠铃卧推', 'sets': 5, 'reps': 5},
            ],
          },
        ],
      });

      // query 走独立只读工具（不在 plan 合并工具里）
      final out = jsonDecode(await executor.execute(const AiToolCall(
        id: 'q',
        name: AiToolSpecs.queryPlans,
        argumentsJson: '{}',
      )));
      expect(out['ok'], isTrue);
      expect(out['today_weekday'], today);
      final todayItems = out['today_items'] as List;
      expect(todayItems.length, 1);
      expect(todayItems.single['exercise_name'], '杠铃卧推');
      expect(todayItems.single['sets'], 5);
    });

    test('preview 文案说清"哪天练多少"，删除用危险样式', () async {
      final created = jsonDecode(await exec('create', {
        'name': '一周三练',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
          {
            'day_of_week': 3,
            'items': [
              {'exercise_name': '深蹲'},
              {'exercise_name': '杠铃卧推'},
            ],
          },
        ],
      }));

      final del = await executor.preview(AiToolCall(
        id: 'p',
        name: AiMergedTools.plan,
        argumentsJson: jsonEncode({'action': 'delete', 'id': created['plan_id']}),
      ));
      expect(del.isDestructive, isTrue);
      expect(del.needsConfirm, isTrue);
      expect(del.detail, contains('一周三练'));
    });

    test('preview 分行列出排期：一天一行，动作带组次', () async {
      final preview = await executor.preview(AiToolCall(
        id: 'p',
        name: AiMergedTools.plan,
        argumentsJson: jsonEncode({
          'action': 'create',
          'name': '一周三练',
          'days': [
            {
              'day_of_week': 1,
              'items': [
                {'exercise_name': '杠铃卧推', 'sets': 4, 'reps': 8},
                {'exercise_name': '深蹲'},
              ],
            },
            {
              // 5 个动作：超过 3 个要走"等 N 个"的收口
              'day_of_week': 3,
              'items': [
                for (var i = 0; i < 5; i++) {'exercise_name': '深蹲', 'sets': 3},
              ],
            },
          ],
        }),
      ));

      expect(preview.rows.map((r) => r.label), ['周一', '周三']);
      expect(preview.rows.first.text, '杠铃卧推 4×8 · 深蹲 3×10');
      expect(preview.rows.last.text, endsWith('等 5 个'),
          reason: '一行塞不下 5 个动作，要收口而不是无限换行');
      expect(preview.confirmLabel, '就这样，建吧');
      expect(preview.cancelLabel, '重新排');
    });

    test('update 的 preview 把 clear_days 写成「休息」行', () async {
      final created = jsonDecode(await exec('create', {
        'name': '一周三练',
        'days': [
          {
            'day_of_week': 1,
            'items': [
              {'exercise_name': '深蹲'},
            ],
          },
        ],
      }));
      final preview = await executor.preview(AiToolCall(
        id: 'p',
        name: AiMergedTools.plan,
        argumentsJson: jsonEncode({
          'action': 'update',
          'id': created['plan_id'],
          'clear_days': [1],
          'days': [
            {
              'day_of_week': 5,
              'items': [
                {'exercise_name': '深蹲'},
              ],
            },
          ],
        }),
      ));
      expect(preview.rows.map((r) => '${r.label}:${r.text}'),
          ['周五:深蹲 3×10', '周一:休息']);
    });
  });
}
