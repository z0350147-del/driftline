import Quickshell

// зона кліку віджета. Рахується з місця й розміру, а не з самого елемента: під час появи він менший, і краї лишались би глухими
Region {
    property var b
    x: Math.floor(b?.x ?? 0); y: Math.floor(b?.y ?? 0); width: Math.ceil(b?.width ?? 0); height: Math.ceil(b?.height ?? 0)
}
