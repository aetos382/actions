using Microsoft.VisualStudio.TestTools.UnitTesting;

[assembly: DoNotParallelize]

namespace Fixture.Tests;

[TestClass]
public sealed class FixtureTests
{
    /// <summary>dotnet-test action を CI で動かすための、必ず成功するテスト。</summary>
    [TestMethod]
    public void 必ず成功する()
    {
    }
}
