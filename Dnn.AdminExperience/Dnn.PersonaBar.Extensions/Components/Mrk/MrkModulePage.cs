// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace Dnn.PersonaBar.Mrk.Components
{
    using System.Runtime.Serialization;

    /// <summary>A page that holds an Eliaweb module.</summary>
    [DataContract]
    public class MrkModulePage
    {
        /// <summary>Gets or sets the page name.</summary>
        [DataMember(Name = "name")]
        public string Name { get; set; }

        /// <summary>Gets or sets the page path (for example /Shop/Admin).</summary>
        [DataMember(Name = "path")]
        public string Path { get; set; }

        /// <summary>Gets or sets the site-relative address.</summary>
        [DataMember(Name = "url")]
        public string Url { get; set; }

        /// <summary>Gets or sets a value indicating whether the page is hidden from the site menu.</summary>
        [DataMember(Name = "hidden")]
        public bool Hidden { get; set; }

        /// <summary>Gets or sets a value indicating whether the page is an admin or host page.</summary>
        [DataMember(Name = "admin")]
        public bool Admin { get; set; }
    }
}
