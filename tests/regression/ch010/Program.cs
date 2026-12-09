// three windows, each with its own web view, attached in turn; Cmd+= must reach all three
var lstViews = new[] { new WebKit.WKWebView(), new WebKit.WKWebView(), new WebKit.WKWebView() };
foreach (var objView in lstViews) YourApp.BlazorZoom.Attach(objView);
YourApp.BlazorZoom.ZoomBy(1);
// the level each web view was given: CSS zoom through its script, PageZoom left at 1
Console.WriteLine(string.Join(" ", lstViews.Select(v => v.PageZoom == 1 ? System.Text.RegularExpressions.Regex.Match(v.Script, @"var z=([0-9.]+)").Groups[1].Value : "PageZoom")));
