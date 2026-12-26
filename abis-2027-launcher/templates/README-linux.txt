ABiS Lin4Neuro ランチャー (Linux)
========================================

  版       : @VERSION@
  作成日時 : @BUILT@
  イメージ : @IMAGE@

■ 使い方 (端末で、このフォルダに移動してから実行します)

  bash 0_Check_Environment.sh       講習の前に、PC が条件を満たしているか確認する
  bash 1_Download_Image.sh          講習の前に、解析環境をダウンロードする (約 20 GB)
  bash 2_Start_Lin4Neuro.sh [共有フォルダ]
                                    講習のたびに、解析環境を起動する
  bash 2_Start_Lin4Neuro_GPU.sh [共有フォルダ]
                                    NVIDIA の GPU を使えるようにして起動する
                                    (NVIDIA のドライバと NVIDIA Container Toolkit が必要)
  bash 2_Use_Terminal.sh            解析環境の起動中に、コンテナの中のシェルを開く
  bash 3_Stop_Lin4Neuro.sh          講習のたびに、解析環境を終了する
  bash 9_Update_launcher.sh         ランチャー自体を新しい版に更新する

  共有フォルダを省略すると、起動時に尋ねます。
  Docker Engine (docker コマンド) があらかじめ必要です。
  lib フォルダの中身は直接実行しないでください。

  2_Use_Terminal で開いたターミナルを閉じても、実行中のコマンドは続きます。
  もう一度 2_Use_Terminal を実行すると、同じ画面に戻れます。
  (3_Stop_Lin4Neuro を実行すると、実行中のコマンドも止まります)

■ ランチャーを新しくするには

  bash 9_Update_launcher.sh を実行してください。新しい版があれば、確認の
  うえで更新し、この README.txt の「版」も新しくなります。
  うまくいかないときは、入手したときと同じ 1 行のコマンドを、もう一度
  端末で実行してください。
  公開されている最新の版は次のページで確認できます:
  @URL@

■ うまくいかないとき

  bash 0_Check_Environment.sh を実行し、できあがった
  abis_check_result.txt をチュートリアルのチャットに送ってください。
  ランチャーの版もその中に書かれています。
