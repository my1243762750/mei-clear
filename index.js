const axios = require('axios');
const puppeteer = require('puppeteer');

// 1. 模拟你的输入数据（脏数据）
const rawInput = "8.48 复制打开抖音，看看【@莫斯哥的作品】和 @木之吟 一起 # 合拍 # 灵魂画手 # 万... https://v.douyin.com/yS0zjyG4uIA/ B@G.II 03/18 odA:/ ";

async function main() {
    console.log(">>> 步骤1: 从文本中提取链接...");
    
    // 正则表达式：匹配 http/https 开头的链接
    const urlRegex = /(https?:\/\/[^\s]+)/g;
    const match = rawInput.match(urlRegex);
    
    if (!match) {
        console.error("未找到链接！");
        return;
    }

    // 抖音生成的链接有时后面会粘连文字，需要清洗一下
    // 这里简单取第一个匹配项，并去掉可能粘连的非URL字符
    let shortUrl = match[0]; 
    console.log("提取到的短链接:", shortUrl);

    console.log("\n>>> 步骤2: 解析短链接，获取真实视频页面...");
    
    try {
        // 关键点：抖音短链接会发生 302 重定向。
        // 我们需要模拟浏览器请求，跟随重定向，拿到最终的 URL。
        const response = await axios.get(shortUrl, {
            maxRedirects: 5, // 允许跟随重定向
            headers: {
                // 必须伪装成手机端 User-Agent，否则可能会跳到桌面版页面或登录页
                'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1'
            }
        });

        // axios 在跟随重定向后，最终的 URL 在 response.request.res.responseUrl 中
        const longUrl = response.request.res.responseUrl;
        console.log("解析后的长链接:", longUrl);

        // 从长链接中提取视频 ID
        // 格式通常是: https://www.douyin.com/video/74628xxxxxxx
        const idMatch = longUrl.match(/video\/(\d+)/);
        if (idMatch) {
            const videoId = idMatch[1];
            console.log("获取到视频 ID:", videoId);
            
            console.log("\n>>> 步骤3: 使用无头浏览器访问视频页面...");
            
            // 使用 puppeteer 启动无头浏览器
            const browser = await puppeteer.launch({
                headless: true, // 无头模式
                args: [
                    '--no-sandbox',
                    '--disable-setuid-sandbox',
                    '--disable-dev-shm-usage',
                    '--disable-accelerated-2d-canvas',
                    '--no-first-run',
                    '--no-zygote',
                    '--single-process',
                    '--disable-gpu'
                ]
            });
            
            try {
                // 创建新页面
                const page = await browser.newPage();
                
                // 设置手机端 User-Agent
                await page.setUserAgent('Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1');
                
                // 设置视口（手机尺寸）
                await page.setViewport({
                    width: 375,
                    height: 667,
                    isMobile: true,
                    hasTouch: true
                });
                
                // 访问视频页面
                await page.goto(longUrl, {
                    waitUntil: 'networkidle2', // 等待网络空闲
                    timeout: 30000
                });
                
                console.log("页面加载完成，开始提取视频链接...");
                
                // 执行 JavaScript 代码来提取无水印视频链接
                const videoUrl = await page.evaluate(() => {
                    // 尝试从 window.__playinfo__ 中提取
                    if (window.__playinfo__) {
                        const playinfo = window.__playinfo__;
                        if (playinfo.video && playinfo.video.play_addr && playinfo.video.play_addr.url_list) {
                            return playinfo.video.play_addr.url_list[0];
                        }
                    }
                    
                    // 尝试从 window._playinfo_ 中提取
                    if (window._playinfo_) {
                        const playinfo = window._playinfo_;
                        if (playinfo.video && playinfo.video.play_addr && playinfo.video.play_addr.url_list) {
                            return playinfo.video.play_addr.url_list[0];
                        }
                    }
                    
                    // 尝试从页面元素中提取
                    const videoElements = document.querySelectorAll('video');
                    for (let video of videoElements) {
                        if (video.src) {
                            return video.src;
                        }
                        if (video.getAttribute('src')) {
                            return video.getAttribute('src');
                        }
                    }
                    
                    // 尝试从 JSON-LD 中提取
                    const scriptElements = document.querySelectorAll('script[type="application/ld+json"]');
                    for (let script of scriptElements) {
                        try {
                            const json = JSON.parse(script.textContent);
                            if (json.contentUrl) {
                                return json.contentUrl;
                            }
                            if (json.video && json.video.contentUrl) {
                                return json.video.contentUrl;
                            }
                        } catch (e) {
                            // 继续尝试
                        }
                    }
                    
                    // 尝试从所有脚本中提取
                    const allScripts = document.querySelectorAll('script');
                    for (let script of allScripts) {
                        const content = script.textContent;
                        if (content.includes('play_addr') && content.includes('url_list')) {
                            // 寻找 play_addr 的 URL
                            const urlRegex = /play_addr.*?url_list.*?\[(.*?)\]/;
                            const match = content.match(urlRegex);
                            if (match) {
                                // 提取第一个 URL
                                const urlMatch = match[1].match(/"(https?:\/\/[^\"]+)"/);
                                if (urlMatch) {
                                    return urlMatch[1];
                                }
                            }
                        }
                    }
                    
                    return null;
                });
                
                if (videoUrl) {
                    // 步骤4.1: 处理视频链接，去除水印
                    let finalVideoUrl = videoUrl;
                    if (finalVideoUrl.includes('playwm')) {
                        finalVideoUrl = finalVideoUrl.replace('playwm', 'play');
                        console.log("\n>>> 步骤4: 成功获取到无水印视频链接:");
                        console.log(finalVideoUrl);
                    } else {
                        console.log("\n>>> 步骤4: 成功获取到无水印视频链接:");
                        console.log(finalVideoUrl);
                    }
                } else {
                    console.error("未能提取到视频链接，尝试备选方案...");
                    
                    // 备选方案：获取页面源码，然后在 Node.js 中解析
                    const pageSource = await page.content();
                    
                    // 尝试从页面源码中提取所有可能的视频链接
                    const urlRegex = /https?:\/\/[^\s\"\']+\.mp4[^\s\"\']*/g;
                    const matches = pageSource.match(urlRegex);
                    
                    if (matches) {
                        // 去重并过滤
                        const uniqueUrls = [...new Set(matches)];
                        console.log("\n>>> 步骤4: 从页面源码中提取到的视频链接:");
                        uniqueUrls.forEach((url, index) => {
                            console.log(`${index + 1}. ${url}`);
                        });
                    } else {
                        console.error("未能从页面中提取到任何视频链接");
                    }
                }
                
            } catch (puppeteerError) {
                console.error("使用无头浏览器时出错:", puppeteerError.message);
            } finally {
                // 关闭浏览器
                await browser.close();
            }
        } else {
            console.log("未能从链接中提取视频 ID，可能是图文集合或直播链接。");
        }

    } catch (error) {
        console.error("解析出错:", error.message);
    }
}

main();