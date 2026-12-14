
package de.cau.cs.kieler.sccharts.processors.json;

import java.util.List;
import javax.annotation.processing.Generated;
import com.google.gson.annotations.Expose;
import com.google.gson.annotations.SerializedName;

@Generated("jsonschema2pojo")
public class Region {

    /**
     * 
     * (Required)
     * 
     */
    @SerializedName("id")
    @Expose
    private String id;
    @SerializedName("label")
    @Expose
    private String label;
    /**
     * 
     * (Required)
     * 
     */
    @SerializedName("states")
    @Expose
    private List<State> states;
    /**
     * 
     * (Required)
     * 
     */
    @SerializedName("variables")
    @Expose
    private List<Variable> variables;
    @SerializedName("for")
    @Expose
    private For _for;

    /**
     * 
     * (Required)
     * 
     */
    public String getId() {
        return id;
    }

    /**
     * 
     * (Required)
     * 
     */
    public void setId(String id) {
        this.id = id;
    }

    public String getLabel() {
        return label;
    }

    public void setLabel(String label) {
        this.label = label;
    }

    /**
     * 
     * (Required)
     * 
     */
    public List<State> getStates() {
        return states;
    }

    /**
     * 
     * (Required)
     * 
     */
    public void setStates(List<State> states) {
        this.states = states;
    }

    /**
     * 
     * (Required)
     * 
     */
    public List<Variable> getVariables() {
        return variables;
    }

    /**
     * 
     * (Required)
     * 
     */
    public void setVariables(List<Variable> variables) {
        this.variables = variables;
    }

    public For getFor() {
        return _for;
    }

    public void setFor(For _for) {
        this._for = _for;
    }

}
