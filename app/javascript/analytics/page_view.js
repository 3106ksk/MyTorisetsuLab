let lastPageName

document.addEventListener("turbo:load", () => {
  const pageName = document.body.dataset.analyticsPageName
  const pagePath = document.body.dataset.analyticsPagePath

  if (!window.gtag || !pageName) return
  if (pageName === lastPageName) return

  const cameFromThisApp = document.referrer.startsWith(window.location.origin)

  window.gtag("set", {
    page_title: pageName,
    page_location: window.location.origin + pagePath,
    page_referrer: cameFromThisApp ? "" : document.referrer
  })
  window.gtag("event", "page_view")

  lastPageName = pageName
})
