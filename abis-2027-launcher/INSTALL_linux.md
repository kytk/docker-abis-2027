# ABiS Lin4Neuro ランチャーの入手方法（Linux）

Docker Engine（`docker` コマンド）があらかじめ必要です。

## 手順

1. **端末を開きます。**

2. **次の 1 行をコピーして端末に貼り付け、`Enter` を押します。**

   ```
   set -o pipefail; curl -fsSL https://github.com/kytk/abis-web-2027/releases/latest/download/abis-2027-launcher-linux.tar.gz | tar xz -C ~ && cd ~/abis-2027-launcher-linux && cat README.txt
   ```

   ホームフォルダに `abis-2027-launcher-linux` フォルダができ、そこに移動して
   使い方（`README.txt`）を表示します。

3. **このフォルダで、次のように実行します。**

   | コマンド | 使うとき |
   |---|---|
   | `bash 0_Check_Environment.sh` | 講習の前に、PC が条件を満たしているか確認する |
   | `bash 1_Download_Image.sh` | 講習の前に、解析環境をダウンロードする（約 20 GB） |
   | `bash 2_Start_Lin4Neuro.sh [共有フォルダ]` | 講習のたびに、解析環境を起動する |
   | `bash 2_Start_Lin4Neuro_GPU.sh [共有フォルダ]` | NVIDIA の GPU を使えるようにして起動する |
   | `bash 2_Use_Terminal.sh` | 解析環境の起動中に、コンテナの中のシェルを開く |
   | `bash 3_Stop_Lin4Neuro.sh` | 講習のたびに、解析環境を終了する |
   | `bash 9_Update_launcher.sh` | ランチャー自体を新しい版に更新する |

   `2_Use_Terminal` で開いたターミナルを閉じても、実行中のコマンドは続きます。もう一度
   `2_Use_Terminal` を実行すると、同じ画面に戻れます。
   （`3_Stop_Lin4Neuro` を実行すると、実行中のコマンドも止まります。）

## GPU を使う場合

`2_Start_Lin4Neuro_GPU.sh` は、コンテナに NVIDIA の GPU を渡して起動します
（`docker run --gpus all`）。次の 2 つが必要です。

- NVIDIA の GPU とドライバ（`nvidia-smi` が動くこと）
- [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)。
  インストール後に次を実行します。

  ```
  sudo nvidia-ctk runtime configure --runtime=docker
  sudo systemctl restart docker
  ```

GPU を使うのは FSL の `eddy`（GPU があれば自動で GPU 版の `eddy_cuda` が動きます）、`bedpostx_gpu`、`probtrackx2_gpu` などです。
FreeSurfer（SynthSeg など）はこのイメージでは GPU を使いません。
GPU がなくてもチュートリアルはすべて `2_Start_Lin4Neuro.sh` で行えます。

## ランチャーを新しくするとき

`bash 9_Update_launcher.sh` を実行してください。公開されている最新の版を調べ、新しい版が
あれば、確認のうえで更新します。共有フォルダと解析環境（イメージ）は変更しません。
「解析環境も新しくなりました」と表示されたら、続けて `bash 1_Download_Image.sh` を実行してください。

フォルダに `9_Update_launcher.sh` がない場合（以前の版）や、更新がうまくいかない場合は、
入手したときと同じ 1 行をもう一度実行してください。ランチャーのファイルが上書きされます。
いま使っている版は、フォルダの中の `README.txt` の「版」の行で確認できます。
