// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace DotNetNuke.Web.InternalServices;

using System.Net;
using System.Net.Http;
using System.Web.Http;

using DotNetNuke.UI;
using DotNetNuke.Web.Api;

/// <summary>MRK Platform (Eliaweb): saves the Persona Bar "hidden always" choice of the signed-in user (see <see cref="MrkPersonaBarToggle"/>).</summary>
[DnnAuthorize]
public class MrkPersonaBarController : DnnApiController
{
    /// <summary>Saves the choice: mode "always" hides the Persona Bar on every sign-in, "shown" shows it again.</summary>
    /// <param name="request">The choice.</param>
    /// <returns>204 when saved, 400 for an unknown mode.</returns>
    [HttpPost]
    [ValidateAntiForgeryToken]
    public HttpResponseMessage Mode(ModeRequest request)
    {
        string mode = request?.Mode;
        if (mode != "always" && mode != "shown")
        {
            return this.Request.CreateResponse(HttpStatusCode.BadRequest);
        }

        MrkPersonaBarToggle.SetHiddenAlways(this.UserInfo.UserID, this.PortalSettings.PortalId, mode == "always");
        return this.Request.CreateResponse(HttpStatusCode.NoContent);
    }

    /// <summary>The body of <see cref="Mode"/>.</summary>
    public class ModeRequest
    {
        /// <summary>Gets or sets the mode: "always" or "shown".</summary>
        public string Mode { get; set; }
    }
}
