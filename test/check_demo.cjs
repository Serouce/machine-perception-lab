// Необязательная проверка готовой страницы. Нужны Node.js, playwright и Chrome.
// Запуск из корня проекта — node test/check_demo.cjs
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const {pathToFileURL} = require("node:url")
const {chromium} = require("playwright")

const root = path.resolve(__dirname,"..")
const run = path.join(root,"results","001","run-01")
const records = name => fs.readFileSync(path.join(run,name+".csv"),"utf8")
    .trim().split(/\r?\n/).slice(1).map(r=>r.split(","))
const expected = new Map(records("trials").map(t=>[t.slice(0,4).join(","),t.slice(4)]))
const totals = records("summary").map(([n,b,c,w,u,,ratio])=>
    [({88:2,441:10,4410:100})[n]+" / "+b,c,w,u,(100*Number(ratio)).toFixed(2).replace(".",",")+" %"])

async function exercise(browser,width){
    const page = await browser.newPage({viewport:{width,height:960},reducedMotion:"reduce"})
    const errors = []
    page.on("pageerror",e=>errors.push(e.name))
    await page.route("**/*",route=>{
        if(route.request().url().startsWith("file:")) return route.continue()
        errors.push("network")
        return route.abort()
    })
    await page.goto(pathToFileURL(path.join(root,"demo","index.html")).href)
    const app = page.locator(".ear-lab")
    const field = name => app.locator('[data-el="'+name+'"]')
    const save = (el,label) => el.screenshot({path:path.join(root,"output","playwright",width+"-"+label+".png")})
    const fit = async () => assert(await app.evaluate(r=>r.scrollWidth<=r.clientWidth+1))
    await fit()
    assert(!await field("answer").isVisible())
    assert(!/−60|−22|254|CSV|\d°/.test(await app.innerText()))
    await save(app,"start")
    await field("lag").focus()
    for(let j=0;j<22;j++) await page.keyboard.press("ArrowLeft")
    assert.equal(await field("count").innerText(),"35 из 48 пар")
    await app.getByRole("button",{name:"Слева",exact:true}).press("Enter")
    await field("reveal").press("Enter")
    assert.match(await field("truth").innerText(),/слева · −60°/)
    assert.equal(await field("answer").locator("svg").count(),4)
    await fit()
    await save(field("decisions"),"answers")
    await field("jump").click()
    await field("again").press("Enter")
    assert(!await field("answer").isVisible())
    assert.equal(await app.locator("[aria-pressed=true]").count(),0)
    await field("reveal").click()
    assert.match(await field("decisions").innerText(),/31 из 48/)
    await field("toy").click()
    await field("reveal").click()
    assert.match(await field("decisions").innerText(),/Ничья.*81/)
    const results = await app.evaluate(node=>{
        const el = name => node.querySelector('[data-el="'+name+'"]')
        const out = []
        for(let i=1;i<=864;i++){
            el("number").value=i
            el("number").dispatchEvent(new Event("change"))
            if(!el("answer").hidden || el("key").textContent || el("lag").value!=="0")
                throw Error("Сохранилась подсказка")
            el("reveal").click()
            const key = el("key").textContent.split("·")[1].replaceAll(" ","")
            const pair = Array.from(el("decisions").children,e=>[e.querySelector("strong").textContent,e.textContent])
            out.push([key,pair,el("truth").textContent])
        }
        return out
    })
    const shown = await field("table").locator("tbody tr").evaluateAll(rows=>
        rows.map(tr=>Array.from(tr.cells,td=>td.textContent)))
    assert.deepEqual(shown,totals)
    const seen = new Set()
    for(const [key,pair,truth] of results){
        const a = Number(key.split(",")[0])
        assert(truth.includes(a===0?"прямо перед головой":a<0?"слева":"справа"))
        for(const [j,[answer,desc]] of pair.entries()){
            const id = key+","+(j===0?1:16)
            const [lag,d,reason] = expected.get(id)
            seen.add(id)
            assert.equal(answer,({left:"слева",right:"справа",undetermined:"не определено"})[d])
            const label = reason==="tie"?"Ничья":reason==="zero"?"пик при нуле":
                "Сдвиг "+(Number(lag)>0?"+":"")+lag.replace("-","−")+"."
            assert(desc.includes(label),id)
        }
    }
    assert.equal(seen.size,1728)
    assert.deepEqual(errors,[])
    await page.close()
    console.log(width,"px · 1728 ответов и сводка совпали · сетевых запросов нет")
}
async function main(){
    const browser = await chromium.launch({channel:"chrome",headless:true})
    try {
        for(const width of [1280,390]) await exercise(browser,width)
    } finally {
        await browser.close()
    }
}
main().catch(e=>{console.error(e);process.exitCode=1})
