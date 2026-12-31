// Node.js test harness. Run after python build.py.
const fs=require('fs'),vm=require('vm'),assert=require('assert')
for(let folder of ['03_SQL']){
 let els={},ctx={document:{getElementById:id=>els[id]??={}},console}
 let js=fs.readFileSync('index.html','utf8').split('<script>')[1].split('</script>')[0]
 let n=0
 js=js.replace("el('filters').onchange=draw;draw()", "el('filters').onchange=draw")
 vm.createContext(ctx);vm.runInContext(js,ctx)
 let opts=[...els.filters.innerHTML.matchAll(/select id="(.*?)">(.+?)<\/select>/g)].map(m=>[m[1],[...m[2].matchAll(/<option>(.*?)<\/option>/g)].map(x=>x[1])])
 function run(i){if(i<opts.length){let [k,arr]=opts[i];for(let x of arr){els[k]={value:x};run(i+1)}return}
 ctx.draw();let out=els.out.innerHTML;assert(!/undefined|NaN|Infinity/.test(out))
 n++}
 run(0);console.log(folder,n,'combinations passed')
}
