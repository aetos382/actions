using System;
using Microsoft.VisualStudio.TestTools.UnitTesting;

[assembly: DoNotParallelize]

namespace Fixture.Tests;

[TestClass]
public sealed class FixtureTests
{
    /// <summary>dotnet-test action が、テストの失敗をステップの失敗にすることを、CI で確かめるために使う。</summary>
    [TestMethod]
    public void 環境変数FIXTURE_FAILが空でないとき_失敗する()
    {
        Assert.IsTrue(string.IsNullOrEmpty(Environment.GetEnvironmentVariable("FIXTURE_FAIL")));
    }
}
