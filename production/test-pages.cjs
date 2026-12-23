// Exercise the deployed build in a fresh Chrome profile. Review the board screenshots
// alongside the deterministic assertions in game/tests/input.gd.
const {chromium} = require('playwright-core')
const fs = require('node:fs')
const root = 'https://nomadmisha.github.io/aether-genesis/'
async function test(browser) {
  fs.mkdirSync('screens', {recursive:true})
  const page = await browser.newPage({viewport:{width:1200,height:540},hasTouch:true})
  page.on('console', msg => {
    if (msg.type()==='error' || msg.text().includes('WebGL')) console.log(msg.text())
  })
  page.on('pageerror', console.error)
  const snap = async name => {
    await page.waitForTimeout(3000)
    await page.screenshot({path:'screens/'+name+'.png'})
    console.log(name)
  }
  async function open(query, name) {
    await page.goto(root+query)
    await page.waitForSelector('#curtain',{state:'detached',timeout:60000})
    await snap(name)
  }
  const session = await page.context().newCDPSession(page)
  async function swipe(x,y,dy,name) {
    for (const [type,offset] of [['touchStart',0],['touchMove',dy/2],['touchMove',dy],['touchEnd',0]]) {
      const touchPoints = type==='touchEnd' ? [] : [{x,y:y+offset}]
      await session.send('Input.dispatchTouchEvent',{type,touchPoints})
      await page.waitForTimeout(120)
    }
    await snap(name)
  }
  await open('', 'start')
  await swipe(571,206,58,'saved')
  await open('?flight=1','practice')
  await swipe(687,206,58,'plane')
  await swipe(687,322,-58,'impact')
  await open('', 'restored')
  await page.setViewportSize({width:1024,height:768})
  await snap('tablet')
  await page.goto(root+'case/#flight')
  await page.screenshot({path:'screens/case.png'})
  for (const video of await page.locator('video').all()) {
    await video.evaluate(el=>el.play())
    await page.waitForFunction(el=>el.currentTime>0.5,await video.elementHandle())
    console.log('Playing',await video.evaluate(el=>el.currentSrc))
    await video.evaluate(el=>el.pause())
  }
  for (const button of await page.locator('[data-tone]').all()) {
    await button.click()
    await page.waitForFunction(el=>el.classList.contains('audible'),await button.elementHandle())
    console.log('Playing',await button.innerText())
  }
  await page.click('#lang')
  await page.getByText('Four rubies take flight').waitFor()
  await page.goto(root+'case/?lang=en#flight')
  await page.screenshot({path:'screens/english.png'})
}
chromium.launch({channel:'chrome',args:['--enable-unsafe-swiftshader']})
  .then(async browser=>{try {await test(browser)} finally {await browser.close()}})
  .catch(error=>{console.error(error);process.exitCode=1})
