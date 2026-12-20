// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace Dnn.PersonaBar.Mrk.Components
{
    using System;
    using System.Globalization;

    /// <summary>One Eliaweb module in the Persona Bar group.</summary>
    public class MrkMenuEntry
    {
        /// <summary>Initializes a new instance of the <see cref="MrkMenuEntry"/> class.</summary>
        /// <param name="identifier">The Persona Bar menu identifier.</param>
        /// <param name="moduleName">The DesktopModule ModuleName, or <see langword="null"/> for the Skin.</param>
        /// <param name="definition">The module definition that marks the main page, or <see langword="null"/> for any.</param>
        /// <param name="order">The order inside the group.</param>
        /// <param name="english">The English name.</param>
        /// <param name="persian">The Persian name.</param>
        /// <param name="arabic">The Arabic name.</param>
        /// <param name="hash">The part added after the page address (for example #/admin), or <see langword="null"/>.</param>
        public MrkMenuEntry(string identifier, string moduleName, string definition, int order, string english, string persian, string arabic, string hash = null)
        {
            this.Identifier = identifier;
            this.ModuleName = moduleName;
            this.Definition = definition;
            this.Order = order;
            this.English = english;
            this.Persian = persian;
            this.Arabic = arabic;
            this.Hash = hash ?? string.Empty;
        }

        /// <summary>Gets the Persona Bar menu identifier.</summary>
        public string Identifier { get; }

        /// <summary>Gets the DesktopModule ModuleName (<see langword="null"/> for the Skin).</summary>
        public string ModuleName { get; }

        /// <summary>Gets the module definition that marks the main page (<see langword="null"/> for any).</summary>
        public string Definition { get; }

        /// <summary>Gets the order inside the group.</summary>
        public int Order { get; }

        /// <summary>Gets the English name.</summary>
        public string English { get; }

        /// <summary>Gets the Persian name.</summary>
        public string Persian { get; }

        /// <summary>Gets the Arabic name.</summary>
        public string Arabic { get; }

        /// <summary>Gets the part added after the page address (for example #/admin for the Store dashboard).</summary>
        public string Hash { get; }

        /// <summary>Gets the name in the current interface language (Persian, Arabic, else English).</summary>
        /// <returns>The name.</returns>
        public string LocalName()
        {
            string culture = CultureInfo.CurrentUICulture.Name;
            if (culture.StartsWith("fa", StringComparison.OrdinalIgnoreCase) || culture.StartsWith("ps", StringComparison.OrdinalIgnoreCase))
            {
                return this.Persian;
            }

            return culture.StartsWith("ar", StringComparison.OrdinalIgnoreCase) ? this.Arabic : this.English;
        }
    }
}
