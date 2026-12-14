/*
 * KIELER - Kiel Integrated Environment for Layout Eclipse RichClient
 * 
 * http://rtsys.informatik.uni-kiel.de/kieler
 * 
 * Copyright ${year} by
 * + Kiel University
 *   + Department of Computer Science
 *     + Real-Time and Embedded Systems Group
 * 
 * This code is provided under the terms of the Eclipse Public License (EPL).
 */
package de.cau.cs.kieler.sccharts.processors.json;

import com.google.gson.GsonBuilder
import com.google.inject.Inject
import de.cau.cs.kieler.kexpressions.Declaration
import de.cau.cs.kieler.kexpressions.IntValue
import de.cau.cs.kieler.kexpressions.ScheduleDeclaration
import de.cau.cs.kieler.kexpressions.ValueType
import de.cau.cs.kieler.kexpressions.ValuedObject
import de.cau.cs.kieler.kexpressions.VariableDeclaration
import de.cau.cs.kieler.kicool.compilation.CodeContainer
import de.cau.cs.kieler.kicool.compilation.Processor
import de.cau.cs.kieler.kicool.compilation.ProcessorType
import de.cau.cs.kieler.sccharts.ControlflowRegion
import de.cau.cs.kieler.sccharts.DelayType
import de.cau.cs.kieler.sccharts.DuringAction
import de.cau.cs.kieler.sccharts.EntryAction
import de.cau.cs.kieler.sccharts.ExitAction
import de.cau.cs.kieler.sccharts.LocalAction
import de.cau.cs.kieler.sccharts.PreemptionType
import de.cau.cs.kieler.sccharts.Region
import de.cau.cs.kieler.sccharts.SCCharts
import de.cau.cs.kieler.sccharts.Scope
import de.cau.cs.kieler.sccharts.State
import de.cau.cs.kieler.sccharts.extensions.SCChartsReferenceExtensions
import de.cau.cs.kieler.sccharts.extensions.SCChartsScopeExtensions
import java.util.HashSet
import java.util.List
import java.util.Set
import org.eclipse.emf.ecore.EObject
import de.cau.cs.kieler.core.properties.Property

import static extension java.lang.String.format
import de.cau.cs.kieler.kexpressions.ReferenceDeclaration
import de.cau.cs.kieler.sccharts.processors.statebased.codegen.java.EnhancedStatebasedJavaCodeSerializeHRExtensions
import de.cau.cs.kieler.kexpressions.ValuedObjectReference
import com.google.inject.Injector
import de.cau.cs.kieler.kexpressions.keffects.extensions.KEffectsSerializeHRExtensions

/**
 * 
 */
public class SCTXToJSON extends Processor<SCCharts, CodeContainer> {

    public static val EFFECT_SERIALIZATION_TYPE = new Property<String>(
        "de.cau.cs.kieler.sccharts.processors.json.serializationType", "basic")

    @Inject
    extension SCChartsScopeExtensions;
    extension KEffectsSerializeHRExtensions serializeExt;
    @Inject
    extension SCChartsReferenceExtensions;

    @Inject
    Injector injector;

//    @Inject
//    extension KExpressionsSerializeExtensions;
    int regionCounter = 0;
    int stateCounter = 0;

    val String namePrefix = ""

    Set<String> scopeNames = new HashSet<String>(List.of("state", "region"));

    /**
     * {@inheritDoc}
     */
    override String getId() {
        return "de.cau.cs.kieler.sccharts.processors.SCTXToJSON";
    }

    /**
     * {@inheritDoc}
     */
    override String getName() {
        return "SCTX to JSON";
    }

    /**
     * {@inheritDoc}
     */
    override ProcessorType getType() {
        return ProcessorType.EXOGENOUS_TRANSFORMATOR;
    }

    /**
     * {@inheritDoc}
     */
    override void process() {

        serializeExt = switch (getProperty(EFFECT_SERIALIZATION_TYPE)) {
            case "basic":
                injector.getInstance(KEffectsSerializeHRExtensions)
            case "enhanced": {
                val serializer = injector.getInstance(EnhancedStatebasedJavaCodeSerializeHRExtensions)
                serializer.valuedObjectPrefix = ""
                serializer
            }
            default: {
                environment.warnings.add("Effect serialization type is unknown. Using default.")
                injector.getInstance(KEffectsSerializeHRExtensions)
            }
        }

        val cc = new CodeContainer();

        val gson = new GsonBuilder().setPrettyPrinting().disableHtmlEscaping().create();
        this.sourceModel.rootStates.flatMap[it.getAllScopes.toIterable].forEach[collectNames]
        this.sourceModel.rootStates.forEach[renameState]
        val transformedRoots = this.sourceModel.rootStates.map[transformState];
        val fileName = this.sourceModel.name?.hostcodeSafeName ?: "scchart"

        cc.add(fileName + ".json", gson.toJson(transformedRoots));
        this.setModel(cc);

    }

    /**
     * Pre-populate the scopeNames set with names that should not be shadowed
     * (i.e. everything that is part of the interface, like the referenced state or variable names.
     */
    def void collectNames(Scope state) {
        if (state.reference !== null) {
            // TODO: if the target is in the same file as the referencing statement, this causes the target to be renamed
            // in the renaming step. Not directly an issue, but weird.
            val targetName = state.reference.target?.name
            if (targetName !== null) {
                scopeNames.add(targetName.hostcodeSafeName().toLowerCase())
            }
        }

        for (declaration : state.declarations) {
            switch (declaration) {
                VariableDeclaration:
                    declaration.valuedObjects.forEach [
                        scopeNames.add(name.toLowerCase())
                    ]
                default: {
                    // Do nothing here
                }
            }
        }
    }

    def void renameState(State state) {
        val name = if (state.name.nullOrEmpty) {
                // Generate a name with a running number if no state name is set
                namePrefix + '_stateS' + (stateCounter++)
            } else {
                var new_name = namePrefix + state.name.hostcodeSafeName

                // Ensure the name is really unique
                while (scopeNames.contains(new_name.toLowerCase())) {
                    new_name = namePrefix + state.name.hostcodeSafeName + (stateCounter++)
                }
                new_name
            }
        scopeNames.add(name.toLowerCase());

        if (name != state.name) {
            state.label = state.name
            state.name = name
        }

        state.regions.forEach[renameRegion]
    }

    def void renameRegion(Region region) {
        val name = if (region.name.nullOrEmpty) {
                // Generate a name with a running number if no region name is set
                namePrefix + '_regionR' + (regionCounter++)
            } else {
                var new_name = namePrefix + region.name.hostcodeSafeName

                // Ensure the name is really unique
                while (scopeNames.contains(new_name.toLowerCase())) {
                    new_name = namePrefix + region.name.hostcodeSafeName + "_" + (regionCounter++)
                }
                new_name
            }
        scopeNames.add(name.toLowerCase())

        if (name != region.name) {
            region.label = region.name
            region.name = name
        }

        switch (region) {
            ControlflowRegion: {
                region.states.forEach[renameState]
            }
            default: {
            }
        }
    }

    def de.cau.cs.kieler.sccharts.processors.json.Region transformRegion(Region region) {

        switch (region) {
            ControlflowRegion: {
                val transformed = new de.cau.cs.kieler.sccharts.processors.json.Region()
                transformed.id = region.name;
                transformed.label = region.label;
                transformed.states = region.states.map[transformState]
                transformed.variables = region.declarations.flatMap[transformDeclaration].toList

                if (region.counterVariable !== null || region.forStart !== null || region.forEnd !== null) {
                    transformed.^for = constructFor(region)
                }

                transformed
            }
            default: {
                environment.errors.add("Cannot handle region %s of type %s.".format(region.name, region.class.name))
                null
            }
        }
    }

    def de.cau.cs.kieler.sccharts.processors.json.For constructFor(ControlflowRegion region) {
        val constructed = new de.cau.cs.kieler.sccharts.processors.json.For()

        constructed.indexVar = region.counterVariable?.name

        val start = region.forStart
        constructed.from = switch (start) {
            IntValue:
                start.value
            default: {
                environment.errors.add(
                    "For region %s has non integer start value %s.".format(region.name, start.serialize))
                0
            }
        }

        val end = region.forEnd

        constructed.to = switch (end) {
            IntValue:
                end.value
            default: {
                environment.errors.add(
                    "For region %s has non integer start value %s.".format(region.name, start.serialize))
                0
            }
        }

        constructed
    }

    def de.cau.cs.kieler.sccharts.processors.json.State transformState(State state) {

        val transformed = new de.cau.cs.kieler.sccharts.processors.json.State();

        transformed.id = state.name
        transformed.label = state.label
        transformed.actions = state.actions.map[transformAction]
        transformed.transitions = state.outgoingTransitions.map[transformTransition]
        transformed.variables = state.declarations.flatMap[transformDeclaration].toList
        transformed.isInitial = state.isInitial()
        transformed.isFinal = state.isFinal()
        transformed.isConnector = state.connector
        transformed.regions = state.regions.map[transformRegion]

        if (state.reference !== null) {
            transformed.reference = new Reference();
            val bindings = state.createBindings
            transformed.reference.targetID = state.reference.target?.name
            transformed.reference.targetFile = state.reference.target?.eResource()?.URI?.toString
            // TODO: maybe add structure to the binding.
            transformed.reference.parameters = bindings.map [
                val source = it.sourceExpression.serializeHR;
                val target = it.targetValuedObject.name
                val targetIndices = (it.targetIndices?.map["[" + it.serializeHR + "]"]?.join() ?: "")
                source + " to " + target + targetIndices
            ]
        }

        return transformed
    }

    def Action transformAction(LocalAction action) {
        val transformed = new Action()

        transformed.label = action.label
        transformed.type = switch (action) {
            DuringAction:
                Action.Type.DURING
            EntryAction:
                Action.Type.ENTRY
            ExitAction:
                Action.Type.EXIT
            default: {
                environment.errors.add("Cannot handle action %s of type %s.".format(action.label, action.class.name))

                null
            }
        }

        transformed.isImmediate = action.delay.equals(DelayType.IMMEDIATE)
        transformed.guard = action.trigger?.serializeHR()?.toString
        transformed.action = String.valueOf(action.effects.serializeHR())

        return transformed
    }

    def Transition transformTransition(de.cau.cs.kieler.sccharts.Transition transition) {
        val transformed = new Transition()

        transformed.label = transition.label
        transformed.targetID = transition.targetState?.name
        if (transformed.targetID === null) {
            environment.errors.add("Transition %s has no target state.".format(transition.toString()))
        }
        transformed.isImmediate = transition.delay.equals(DelayType.IMMEDIATE)
        transformed.preemption = switch (transition.preemption) {
            case PreemptionType.TERMINATION: Transition.Preemption.TERMINATION
            case PreemptionType.STRONG: Transition.Preemption.STRONG
            case PreemptionType.WEAK: Transition.Preemption.WEAK
            case PreemptionType.UNDEFINED: Transition.Preemption.WEAK
        }
        transformed.history = switch (transition.history) {
            case RESET:
                false
            case DEEP:
                true
            case SHALLOW: {
                environment.warnings.add(
                    "Shallow history for transition %s is not supported. Changing to deep history.".format(
                        transition.toString()));
                true
            }
        }
        transformed.guard = transition.trigger?.serializeHR()?.toString
        if (transition.triggerDelay != 1) {
            environment.errors.add(
                "Count Delay of %d for transition %s is not supported.".format(transition.triggerDelay,
                    transition.toString())
            )
        }
        transformed.action = if(!transition.effects.isEmpty()) transition.effects.serializeHR()?.toString

        return transformed
    }

    def List<Variable> transformDeclaration(Declaration declaration) {
        switch (declaration) {
            VariableDeclaration:
                declaration.valuedObjects.map [
                    transformVariable(declaration.type, declaration.input, declaration.output, declaration.const,
                        declaration.hostType)
                ]
            ScheduleDeclaration: {
                environment.warnings.add(
                    "Ignoring schedule declaration on %s.".format(declaration.eContainer.maybeLabel)
                )
                List.of()
            }
            ReferenceDeclaration: {
//                println("ReferenceDeclaration " + declaration)                
                List.of()
            }
            default: {
                environment.errors.add(
                    "Cannot handle declaration %s of type %s.".format(declaration.toString(), declaration.class.name))
                List.of()
            }
        }

    }

    def Variable transformVariable(ValuedObject v, ValueType t, boolean isInput, boolean isOutput, boolean isConst,
        String hostType) {
        val transformed = new Variable()

        transformed.id = v.name
        // TODO: maybe we should explicitly declare this to be a host type somehow, maybe by introducing a separate field in the schema.
        transformed.type = t == ValueType.HOST ? hostType : t.literal
        transformed.initialValue = v.initialValue?.serializeHR()?.toString()
        transformed.isInput = isInput
        transformed.isOutput = isOutput
        transformed.isConst = isConst
        transformed.cardinalities = v.cardinalities?.map [
            switch (it) {
                IntValue:
                    it.value as Object
                ValuedObjectReference:
                    it.valuedObject?.name
                default: {
                    environment.warnings.add(
                        "Ignoring non-literal cardinality '%s' on %s".format(it.serializeHR, v.name))
                    null
                }
            }
        ].filterNull.toList ?: List.of()

        return transformed
    }

    protected def hostcodeSafeName(String string) {
        if(string === null) return ""
        string.replaceAll("[\\s-]", "_")
    }

    private def maybeLabel(EObject obj) {
        if (obj instanceof Scope) {
            obj.label
        } else {
            obj.toString()
        }
    }
}
