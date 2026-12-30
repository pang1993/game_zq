# 峡江入楚 · 数据与取舍

《荆州风云》的战略地图和峡江巡游共用本图。在选势力页按 **P** 进入巡游。也可在项目根目录执行 `godot --path . -- --atlas`。所有地理数据随工程离线提供。

## 地理数据

- Terrain Tiles was accessed on 2026-12-15 from [Registry of Open Data on AWS](https://registry.opendata.aws/terrain-tiles/). Mapzen / Tilezen Terrain Tiles. Global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data from the U.S. National Oceanic and Atmospheric Administration. [Source attribution](https://github.com/tilezen/joerd/blob/master/docs/attribution.md).
- Made with Natural Earth. [Rivers + lake centerlines, 1:10m](https://www.naturalearthdata.com/downloads/10m-physical-vectors/10m-rivers-lake-centerlines/), v5.0.0. [Public domain terms](https://www.naturalearthdata.com/about/terms-of-use/).

以东经 110.91°、北纬 30.71° 为中心做局部等距圆柱近似投影，x 轴向东、z 轴向南，平面单位为公里。高程采用 Terrarium 第 8 级的 24 个数据块，横向编号 204 至 209，纵向编号 103 至 106。将高度插值到 641 × 493 个采样点，间距约一公里，负高程异常点归零。每个采样点的海拔米数与至河道的绘制距离各用一个小端无符号 16 位数保存到 `relief.bin`。长江航线单独存为经纬度点列 `changjiang.csv`。只取了本区域部分水系，支流在绘制时缩窄。

在安装了 NumPy 和 Pillow 的开发环境中，可以在项目根目录执行 `python3 gorge/build_region.py /private/tmp/hs-geo` 重建数据。首次重建需要联网，后续可复用缓存。游玩时无需 Python 和网络。

## 荆襄争夺 · 北部扩展

北部扩展沿用上述 Terrain Tiles 与 Natural Earth 数据、投影和采样间距。高度块使用第 8 级横向 204 至 209、纵向 101 至 103。将北侧 184 行写入 `north.bin`，运行时与原网格拼成 641 × 677 个采样点。汉水航道保存为 `han.csv`。长江、汉水和所有据点在同一幅荆襄地图中加载。襄阳城楼按展示比例向西平移 3.5 个地图单位，避开汉水弯道，渡口和驿道仍从原位置接入。

在项目根目录执行 `python3 gorge/build_north.py /private/tmp/hs-geo` 可单独重建北部数据。地名采用近似锚点，襄樊两城为适配模型和渡河操作加大了间距。军寨、渡口、驿道、阵营部署及势力边界按玩法设计。底图表现现代山川，无法还原汉末的河道、疆界与城址。

## 古地名与游戏表现

- [重庆市政府介绍瞿塘峡和夔门](https://admin.cq.gov.cn/zjcq/cycq/zmjd/zqaaaaajjq/202606/t20260604_15729050.html)，[宜昌市史志研究中心介绍西陵峡和南津关](https://ycsq.yichang.gov.cn/content-37448-970441-1.html)。图中的两处关楼用作地理标志，建筑形制和位置经过艺术处理。
- [宜昌市民政局介绍秭归](https://mzj.yichang.gov.cn/content-63849-996080-1.html)，[宜昌历史沿革](https://img.yichang.gov.cn/content-4281-1004064-1.html)，[湖北省委外办介绍荆州与江陵](https://www.fohb.gov.cn/info/2022-08/20220810155800_189.html)。四城以古地名标记相应区域。
- 巫山港、巴东港、枝江港是依现代江岸地名选取的游戏泊位。当阳连接夷陵、枝江港与江陵的驿道用于陆路行军。古代城址、渡口、关楼和道路均未做考古级复原。
- 现代河道与汉末水系有差异。为了在全图看清三峡，山高在显示时放大，近岸坡度受限，航道和建筑加宽。城关港模型向岸边留出空间。巡游里程按平滑后的图上河道估算，不应用于导航。行军、粮运和占领按游戏内的水陆路线结算。
