// 1. Function to read URL parameters
function getQueryParameter(name) {
    const urlParams = new URLSearchParams(window.location.search);
    return urlParams.get(name);
}

// 2. Sanitise file path: remove path traversal and invalid characters
function sanitisePath(path) {
    return path.replace(/\.\./g, '').replace(/[^a-zA-Z0-9\-_.\/]/g, '');
}

// 3. Save the selected language to localStorage based on the URL path (e.g. /en-US/ or /da-DK/)
function saveLanguage() {
    const match = window.location.pathname.match(/\/([a-zA-Z]{2}-[a-zA-Z]{2})\//);
    if (match) {
        localStorage.setItem('language', match[1]);
    }
}

// 4. Fetch default values from default.txt
async function fetchDefaults() {
    try {
        const response = await fetch('../default.txt');
        if (!response.ok) return {};
        const text = await response.text();
        const values = {};
        text.split('\n').forEach(line => {
            const parts = line.split(':');
            if (parts.length >= 2) {
                const key = parts[0].trim();
                const value = parts.slice(1).join(':').trim();
                if (key && value) values[key] = value;
            }
        });
        return values;
    } catch {
        return {};
    }
}

// Prefer Jekyll-rendered HTML on GitHub Pages, then fall back to Markdown for local HTTP servers.
async function fetchMarkdown(filePath) {
    const htmlPath = filePath.replace(/\.md$/i, '.html');
    const isLocalServer = ['localhost', '127.0.0.1', '::1'].includes(window.location.hostname);
    const paths = htmlPath === filePath
        ? [filePath]
        : isLocalServer
            ? [filePath, htmlPath]
            : [htmlPath, filePath];
    for (const path of paths) {
        const response = await fetch(path);
        if (response.ok) return await response.text();
    }
    throw new Error(`Could not find the file at path: ${filePath}`);
}

function renderMarkdown(markdownText) {
    const textWithoutFrontMatter = markdownText.replace(/^---\r?\n[\s\S]*?\r?\n---(?:\r?\n|$)/, '');
    return marked.marked.parse(textWithoutFrontMatter);
}

// 5. Main initialisation function
async function initPage() {
    // Save the current language so the root page and 404 can remember it
    saveLanguage();

    // Fetch default values from default.txt
    const defaults = await fetchDefaults();

    // Read parameters from the URL (fall back to default.txt, then empty string)
    const titleParam = getQueryParameter('title') || defaults['title'] || '';
    let srcParam = getQueryParameter('src');

    // Define title – sanitised and lowercased to match folder names
    const titleName = sanitisePath(titleParam.trim().toLowerCase());

    // --- STEP A: FETCH AND BUILD MENU ---
    try {
        const menuText = await fetchMarkdown((window.CONTENT_PATH || './') + 'menu.md');
        const menuContainer = document.getElementById('mainmenu');
        menuContainer.innerHTML = renderMarkdown(menuText);

        // Update all menu links to carry the ?title parameter on click
        if (titleName !== '') {
            const links = menuContainer.querySelectorAll('a');
            links.forEach(link => {
                const currentHref = link.getAttribute('href');
                if (currentHref && currentHref.includes('?')) {
                    link.setAttribute('href', currentHref + '&title=' + encodeURIComponent(titleParam));
                }
            });
        }
    } catch (error) {
        console.error('Error loading menu:', error);
        document.getElementById('mainmenu').innerText = 'Menu could not be loaded.';
    }

    // --- STEP B: FETCH AND DISPLAY CONTENT ---
    // If src is missing, default to index.md
    if (!srcParam || srcParam.trim() === '') {
        srcParam = 'index.md';
    }
    srcParam = sanitisePath(srcParam.toLowerCase());

    const subjectParam = getQueryParameter('subject');
    const viewParam = getQueryParameter('view');

    // Build the relative file path:
    // - If view=article → load a locale article from the locale folder
    // - If src=ToC.md and title is set → {title}/{subject}
    // - If src=ToC.md without title    → {title}/ToC.md
    // - Otherwise                      → {src}
    let filePath;
    if (viewParam === 'article') {
        filePath = (window.CONTENT_PATH || './') + '../' + srcParam;
    } else if (srcParam === 'toc.md' && titleName !== '') {
        if (subjectParam && subjectParam.trim() !== '') {
            filePath = './' + titleName + '/' + sanitisePath(subjectParam);
        } else {
            filePath = './' + titleName + '/ToC.md';
        }
    } else {
        filePath = (window.CONTENT_PATH || './') + srcParam;
    }

    const contentContainer = document.getElementById('content');

    try {
        console.log(`Fetching content from: ${filePath}`);
        const contentText = await fetchMarkdown(filePath);
        contentContainer.innerHTML = renderMarkdown(contentText);

    } catch (error) {
        console.error('Error loading content:', error);
        contentContainer.innerHTML = `
            <h1>404 - Content not found</h1>
            <p>The system looked for the file at: <strong>${filePath}</strong></p>
            <p>Please verify that the folder and file exist in your project.</p>
        `;
    }
}

document.addEventListener('DOMContentLoaded', initPage);
