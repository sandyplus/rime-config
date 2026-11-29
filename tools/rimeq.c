// 无界面查询 Rime 候选：不开窗口、不模拟系统按键、不抢焦点。
// 用法: rimeq <码> [码...]   例: rimeq yygy yngk i e
// 编译: clang -I/tmp/rimehdr rimeq.c -o rimeq "/Library/Input Methods/Squirrel.app/Contents/Frameworks/librime.1.dylib"
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "rime_api.h"

int main(int argc, char** argv) {
  if (argc < 2) { fprintf(stderr, "用法: rimeq <码> [码...]\n"); return 2; }

  RimeApi* api = rime_get_api();
  if (!api) { fprintf(stderr, "拿不到 rime api\n"); return 1; }

  // 只读地借用已构建好的 build 目录，绝不碰真实用户目录
  const char* user_dir = getenv("RIMEQ_USER_DIR");
  if (!user_dir) user_dir = "/tmp/rimeq-user";

  RIME_STRUCT(RimeTraits, traits);
  traits.shared_data_dir = "/Library/Input Methods/Squirrel.app/Contents/SharedSupport";
  traits.user_data_dir = user_dir;
  traits.min_log_level = 3;
  traits.log_dir = "";
  traits.distribution_name = "Squirrel";
  traits.distribution_code_name = "Squirrel";
  traits.distribution_version = "1.1.2";
  traits.app_name = "rime.rimeq";

  api->setup(&traits);
  api->initialize(&traits);

  int rc = 0;
  for (int i = 1; i < argc; i++) {
    RimeSessionId s = api->create_session();
    if (!s) { fprintf(stderr, "创建会话失败\n"); rc = 1; break; }
    if (!api->select_schema(s, "wubi98_mint")) { fprintf(stderr, "选方案失败\n"); }
    api->simulate_key_sequence(s, argv[i]);
    // 先看有没有上屏（选词键 ; ' 空格、四码自动上屏、标点顶字都会走这里）
    RIME_STRUCT(RimeCommit, cm);
    if (api->get_commit(s, &cm)) {
      printf("%s -> 上屏[%s]\n", argv[i], cm.text ? cm.text : "");
      api->free_commit(&cm);
      api->destroy_session(s);
      continue;
    }
    RIME_STRUCT(RimeContext, ctx);
    if (api->get_context(s, &ctx)) {
      printf("%s:", argv[i]);
      for (int j = 0; j < ctx.menu.num_candidates; j++) {
        printf(" %s", ctx.menu.candidates[j].text ? ctx.menu.candidates[j].text : "?");
      }
      printf("\n");
      api->free_context(&ctx);
    } else {
      printf("%s: (无候选)\n", argv[i]);
    }
    api->destroy_session(s);
  }

  api->finalize();
  return rc;
}
