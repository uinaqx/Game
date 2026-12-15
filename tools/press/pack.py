"""Assemble a private preview kit from authored artwork and unedited regular-HUD images."""
from hashlib import sha256
from pathlib import Path
import re
import sys
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests'))
from delivery import companions, require

OUT=ROOT/'outputs'
GAMEPLAY={1:'落日岬',3:'霜冠白鹿',6:'赤绡翼龙',8:'鲸背长街',9:'青瓷林',10:'七尾书狐',13:'末班归舟',14:'潜书楼'}


def main():
    bundle={}
    for name in ['商店文案草案.md','第三方声明.txt','发行前核对.md','游玩说明.txt']:
        bundle[name]=(ROOT/'distribution'/name).read_bytes()
    for file in sorted((ROOT/'distribution/licenses').glob('*.txt')):
        bundle['licenses/'+file.name]=file.read_bytes()
    art=OUT/'AshenMoon-Artwork.zip'
    companions(art)
    with ZipFile(art) as z:
        for label in z.namelist():
            if label.split('/')[0] in ('store','library','vector','proofs') or label=='画幅说明.txt':
                bundle[label]=z.read(label)
    require(len([name for name in bundle if name.startswith(('store/','library/'))])==7,'Expected seven art plates')
    images=OUT/'AshenMoon-Gallery.zip'
    companions(images)
    texts=[]
    with ZipFile(images) as z:
        for pos,label in GAMEPLAY.items():
            source,=[name for name in z.namelist() if re.search(r'/frames/'+str(pos).zfill(2)+r'-[^/]+\.jpg$',name)]
            name='screens/'+Path(source).name
            texts.append(name+'　'+label)
            bundle[name]=z.read(source)
    for kind in ('Interface.mp4','Teaser-720p.mp4','Teaser.en.srt','Teaser.zh-CN.srt'):
        filename='AshenMoon-'+kind
        alias=filename.replace('Teaser-720p','Teaser')
        bundle['video/'+alias]=(OUT/filename).read_bytes()
    bundle['文件索引.txt']=('''烬月 · 墨海绘卷　　商店预览草案

当前为私人试玩阶段。文件供团队本地审阅，未提交商店。请先阅读发行前核对和第三方声明。
商店文案草案含两种语言。游戏目前为中文界面，英文覆盖对白字幕。后续以实测和发行方确认的范围为准。

store 与 library 文件夹分别存放四张商店题图、游戏库竖图、横幅及透明标识。
vector 提供两色轮廓字，proofs 为缩略校样。正式提交前请重新核对后台当期尺寸和安全区。

video 中的 Interface 是操作演示，从标题进游戏、切换提示、翻阅舆图和藏卷、使用留影。
Teaser 是 60 秒剧情与战斗预告，含经过调度的实机镜头，部分镜头隐藏界面。中文已压入画面，
另附中英文字幕。此处为便于本地看片的 720p 版本，完整高码率片另行提供。

screens 文件夹只收录八幅带普通游玩界面的原始游戏画面。采用分步操作和独立测试存档，
每张分开取景。未进行补画或调色。完整图册另含过场、取景器与招式特写。

'''+'\n'.join(texts)+'\n').encode('utf-8')
    target=OUT/'AshenMoon-PressKit.zip'
    with tempfile.TemporaryDirectory(dir=OUT) as folder:
        staged=Path(folder)/target.name
        with ZipFile(staged,'w') as z:
            for name,data in sorted(bundle.items()):
                z.writestr(name,data,compress_type=ZIP_STORED if name.endswith(('.mp4','.png','.jpg')) else ZIP_DEFLATED)
            z.writestr('SHA256SUMS.txt',''.join(sha256(data).hexdigest()+'  '+name+'\n' for name,data in sorted(bundle.items())))
        companions(staged)
        staged.replace(target)
    print(target,target.stat().st_size,'bytes')


if __name__=='__main__':
    main()
